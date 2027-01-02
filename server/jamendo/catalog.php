<?php
declare(strict_types=1);

// Metadata-only proxy. No audio endpoints, credential disclosure, or user IDs.
const GENRES = ['electronic', 'rock', 'synthwave', 'instrumental'];
const CACHE_SECONDS = 600;
const ERROR_BACKOFF = 600;
const MAX_BODY = 524288;

function response(int $code, array $payload): never {
    http_response_code($code);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    header('X-Content-Type-Options: nosniff');
    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_INVALID_UTF8_SUBSTITUTE | JSON_THROW_ON_ERROR);
    exit;
}
function unavailable(int $code = 503): never {
    response($code, ['headers'=>['status'=>'failed'], 'results'=>[]]);
}
function catalog(string $body): ?array {
    try { $data = json_decode($body, true, 24, JSON_THROW_ON_ERROR); }
    catch (JsonException) { return null; }
    if (!is_array($data) || ($data['headers']['status'] ?? null) !== 'success'
        || !is_array($data['results'] ?? null)) return null;
    $tracks = [];
    $seen = [];
    foreach ($data['results'] as $row) {
        if (!is_array($row)) continue;
        $id = $row['id'] ?? '';
        if (!is_string($id) || !preg_match('/^[1-9][0-9]{0,11}$/D', $id) || isset($seen[$id])) continue;
        $name = $row['name'] ?? null;
        $artist = $row['artist_name'] ?? null;
        if (!is_string($name) || !is_string($artist)) continue;
        $name = trim(preg_replace('/[\x00-\x1f\x7f]/u', ' ', $name) ?? '');
        $artist = trim(preg_replace('/[\x00-\x1f\x7f]/u', ' ', $artist) ?? '');
        if ($name === '' || $artist === '' || strlen($name) > 480 || strlen($artist) > 480) continue;
        $license = $row['license_ccurl'] ?? '';
        if (!is_string($license) || !preg_match('~^https?://creativecommons\.org/licenses/(?:by|by-sa|by-nd|by-nc|by-nc-sa|by-nc-nd)/(?:1\.0|2\.0|2\.5|3\.0|4\.0)/?$~D', $license)) $license = '';
        $tracks[] = ['id'=>$id, 'name'=>$name, 'artist_name'=>$artist, 'license_ccurl'=>$license];
        $seen[$id] = true;
        if (count($tracks) >= 5) break;
    }
    return ['headers'=>['status'=>'success'], 'results'=>$tracks];
}

function request_catalog(string $id, string $genre): ?array {
    if (!function_exists('curl_init')) return null;
    $query = http_build_query(['client_id'=>$id, 'format'=>'json', 'limit'=>5, 'tags'=>$genre], '', '&', PHP_QUERY_RFC3986);
    $body = '';
    $curl = curl_init('https://api.jamendo.com/v3.0/tracks/?'.$query);
    curl_setopt_array($curl, [
        CURLOPT_FOLLOWLOCATION => false, CURLOPT_CONNECTTIMEOUT => 5, CURLOPT_TIMEOUT => 10,
        CURLOPT_SSL_VERIFYPEER => true, CURLOPT_SSL_VERIFYHOST => 2, CURLOPT_HTTPHEADER => ['Accept: application/json'],
        CURLOPT_WRITEFUNCTION => static function($handle, string $chunk) use (&$body): int {
            if (strlen($body) + strlen($chunk) > MAX_BODY) return 0;
            $body .= $chunk;
            return strlen($chunk);
        },
    ]);
    $ok = curl_exec($curl);
    $code = curl_getinfo($curl, CURLINFO_RESPONSE_CODE);
    return $ok !== false && $code === 200 ? catalog($body) : null;
}

function run_endpoint(): never {
    if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'GET') {
        header('Allow: GET');
        unavailable(405);
    }
    $genre = $_GET['genre'] ?? '';
    if (!is_string($genre) || !in_array($genre, GENRES, true) || count($_GET) !== 1) unavailable(400);
    $id = getenv('RACEITUP_JAMENDO_CLIENT_ID') ?: '';
    if (!preg_match('/^[a-zA-Z0-9_-]{4,64}$/D', $id)) unavailable();
    $configured = getenv('RACEITUP_JAMENDO_CACHE_DIR') ?: '';
    $dir = $configured !== '' ? realpath($configured) : false;
    $root = realpath($_SERVER['DOCUMENT_ROOT'] ?? '');
    if (!$dir || !$root || !is_dir($dir) || !is_writable($dir)
        || $dir === $root || str_starts_with($dir, $root.DIRECTORY_SEPARATOR)) unavailable();
    // One lock and cache per allowlisted genre, global to all game clients.
    // Only sanitized metadata is cached; error backoff protects the API quota.
    $path = $dir.DIRECTORY_SEPARATOR.'catalog-'.$genre.'.json';
    if (is_link($path)) unavailable();
    $file = @fopen($path, 'c+');
    if (!$file || !flock($file, LOCK_EX | LOCK_NB)) unavailable();
    rewind($file);
    $stored = json_decode(stream_get_contents($file, MAX_BODY) ?: '', true);
    $now = time();
    if (is_array($stored) && is_int($stored['expires'] ?? null) && $stored['expires'] > $now) {
        $payload = $stored['payload'] ?? null;
        fclose($file);
        if (is_array($payload)) response(200, $payload);
        unavailable();
    }
    $payload = request_catalog($id, $genre);
    $record = json_encode(['expires'=>$now + ($payload === null ? ERROR_BACKOFF : CACHE_SECONDS), 'payload'=>$payload], JSON_THROW_ON_ERROR | JSON_INVALID_UTF8_SUBSTITUTE);
    rewind($file);
    ftruncate($file, 0);
    fwrite($file, $record);
    fflush($file);
    fclose($file);
    if ($payload === null) unavailable();
    response(200, $payload);
}

if (realpath($_SERVER['SCRIPT_FILENAME'] ?? '') === __FILE__) run_endpoint();
