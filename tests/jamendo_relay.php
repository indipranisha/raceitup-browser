<?php
declare(strict_types=1);
require __DIR__.'/../server/jamendo/catalog.php';
function check(bool $ok, string $label): void { if (!$ok) { fwrite(STDERR, "FAIL $label\n"); exit(1); } }
$payload = catalog(json_encode(['headers'=>['status'=>'success','next'=>'private query'], 'results'=>[
    ['id'=>'23560','name'=>'Test track','artist_name'=>'Test artist','license_ccurl'=>'http://creativecommons.org/licenses/by/3.0/','audio'=>'https://example.invalid/song','audiodownload'=>'https://example.invalid/file','waveform'=>'ignored'],
    ['id'=>'23560','name'=>'duplicate','artist_name'=>'artist'],
    ['id'=>'0','name'=>'invalid','artist_name'=>'artist'],
    ['id'=>'123','name'=>'Second','artist_name'=>'Artist','license_ccurl'=>'https://example.invalid/license'],
]]));
check($payload !== null && count($payload['results'])===2, 'filtered results');
check(array_keys($payload['results'][0])===['id','name','artist_name','license_ccurl'], 'metadata allowlist');
check($payload['results'][1]['license_ccurl']==='', 'untrusted license rejected');
check(!isset($payload['headers']['next']), 'no pagination credentials');
check(catalog('invalid')===null && catalog('{"headers":{"status":"failed"}}')===null, 'malformed/error response');
// Exercise the endpoint without contacting the provider. The temporary
// pre-populated private cache acts as a deterministic upstream result.
$cache = sys_get_temp_dir().'/raceitup-jamendo-qa-'.bin2hex(random_bytes(8));
check(mkdir($cache, 0700), 'private QA cache');
$cacheFile = $cache.'/catalog-electronic.json';
file_put_contents($cacheFile, json_encode(['expires'=>time()+600,'payload'=>$payload]));
try {
    $endpoint = realpath(__DIR__.'/../server/jamendo/catalog.php');
    $invoke = static function(array $get, string $method, string $id) use ($endpoint, $cache): array {
        $script = '$_SERVER["REQUEST_METHOD"]='.var_export($method,true).'; $_SERVER["DOCUMENT_ROOT"]='.var_export(__DIR__,true).'; $_GET='.var_export($get,true).'; require '.var_export($endpoint,true).'; register_shutdown_function(function(){fwrite(STDERR,(string)http_response_code());}); run_endpoint();';
        $env = array_merge(getenv(), ['RACEITUP_JAMENDO_CLIENT_ID'=>$id, 'RACEITUP_JAMENDO_CACHE_DIR'=>$cache]);
        $proc = proc_open([PHP_BINARY,'-r',$script], [1=>['pipe','w'],2=>['pipe','w']], $pipes, null, $env);
        if (!is_resource($proc)) return [0,null];
        $out=stream_get_contents($pipes[1]); $err=stream_get_contents($pipes[2]);
        fclose($pipes[1]); fclose($pipes[2]); proc_close($proc);
        return [(int)$err,json_decode($out,true)];
    };
    [$status,$result] = $invoke(['genre'=>'electronic'],'GET','qa_test_id');
    check($status===200 && count($result['results']??[])===2, 'cached metadata endpoint');
    [$status] = $invoke(['genre'=>'../other'],'GET','qa_test_id');
    check($status===400, 'invalid genre rejected');
    [$status] = $invoke(['genre'=>'electronic','client_id'=>'injected'],'GET','qa_test_id');
    check($status===400, 'client credential injection rejected');
    [$status] = $invoke(['genre'=>'electronic'],'POST','qa_test_id');
    check($status===405, 'write request rejected');
    [$status] = $invoke(['genre'=>'electronic'],'GET','');
    check($status===503, 'missing server credential fails closed');
} finally { unlink($cacheFile); rmdir($cache); }
echo "Jamendo relay tests: PASS\n";
