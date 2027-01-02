extends Node
## Catalog metadata only. Audio stays with the provider; the game never
## requests, stores, or plays a remote media URL from this response.
signal changed
const ENDPOINT = "https://api.jamendo.com/v3.0/tracks/"
const RELAY = "https://raceitup.prateekdubey.in/jamendo/catalog.php"
const GENRES = ["electronic", "rock", "synthwave", "instrumental"]
const LIMIT = 5
var client_id = ""
var genre = GENRES[0]
var tracks: Array[Dictionary] = []
var status = "Browse the catalog. The built-in soundtrack remains active."
var busy = false
var last_request_ms = -15000
var http: HTTPRequest

func _ready():
	client_id = OS.get_environment("RACEITUP_JAMENDO_CLIENT_ID").strip_edges()
	if not client_id.is_empty():
		status = "Ready to browse. The built-in soundtrack remains active."
	http = HTTPRequest.new()
	http.timeout = 12
	http.body_size_limit = 524288
	http.max_redirects = 0
	add_child(http)
	http.request_completed.connect(_received)

static func valid_id(value: String) -> bool:
	if value.length() < 4 or value.length() > 64: return false
	for c in value:
		if not c in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-": return false
	return true

static func parse_catalog(body: PackedByteArray) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	var json = JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK: return output
	var parsed = json.data
	if not parsed is Dictionary: return output
	var headers = parsed.get("headers", {})
	if not headers is Dictionary or headers.get("status", "") != "success": return output
	var results = parsed.get("results", [])
	if not results is Array: return output
	var seen = {}
	for entry in results:
		if not entry is Dictionary: continue
		var id = str(entry.get("id", ""))
		if id.is_empty() or id.length() > 12 or seen.has(id): continue
		if not id.is_valid_int() or id.begins_with("-") or id.begins_with("+") or int(id) <= 0: continue
		if not entry.get("name", "") is String or not entry.get("artist_name", "") is String: continue
		var name = str(entry.get("name", "")).replace("\n", " ").replace("\r", " ").strip_edges().substr(0, 120)
		var artist = str(entry.get("artist_name", "")).replace("\n", " ").replace("\r", " ").strip_edges().substr(0, 120)
		if name.is_empty() or artist.is_empty(): continue
		var license_url = str(entry.get("license_ccurl", ""))
		if not license_url.begins_with("https://creativecommons.org/") and not license_url.begins_with("http://creativecommons.org/"):
			license_url = ""
		seen[id] = true
		output.append({"id": id, "name": name, "artist": artist, "license_url": license_url})
		if output.size() >= LIMIT: break
	return output

static func license_label(url: String) -> String:
	var path = url.replace("https://creativecommons.org/", "").replace("http://creativecommons.org/", "")
	var parts = path.split("/", false)
	if parts.size() == 3 and parts[0] == "licenses" and parts[1] in ["by", "by-sa", "by-nd", "by-nc", "by-nc-sa", "by-nc-nd"] and parts[2] in ["1.0", "2.0", "2.5", "3.0", "4.0"]:
		return "CC " + parts[1].to_upper() + " " + parts[2]
	return "License: see Jamendo"

func browse():
	if busy: return
	client_id = client_id.strip_edges()
	if not client_id.is_empty() and not valid_id(client_id):
		status = "Enter a valid Client ID, not a Client Secret."
		changed.emit()
		return
	if Time.get_ticks_msec() - last_request_ms < 15000:
		status = "Please wait 15 seconds between catalog requests."
		changed.emit()
		return
	if not genre in GENRES: genre = GENRES[0]
	last_request_ms = Time.get_ticks_msec()
	busy = true
	tracks.clear()
	status = "Connecting to Jamendo…"
	changed.emit()
	var url = RELAY + "?genre=" + genre.uri_encode()
	# Native developer-only override; public clients never include the Client ID.
	if not OS.has_feature("web") and not client_id.is_empty():
		url = ENDPOINT + "?client_id=" + client_id.uri_encode() + "&format=json&limit=" + str(LIMIT) + "&tags=" + genre.uri_encode()
	if http.request(url, ["Accept: application/json"]) != OK:
		busy = false
		status = "Jamendo unavailable. Offline soundtrack continues."
		changed.emit()

func _received(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
	if not busy: return
	busy = false
	tracks.clear()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		status = "Jamendo unavailable. Offline soundtrack continues."
	else:
		tracks = parse_catalog(body)
		status = "Open a track on Jamendo. Game playback requires separate rights." if not tracks.is_empty() else "No catalog results; try another genre."
	changed.emit()

func cancel():
	if not busy: return
	busy = false
	http.cancel_request()
	status = "Catalog request cancelled. Offline soundtrack continues."

func open_track(id: String):
	if tracks.any(func(item): return item.id == id):
		OS.shell_open("https://www.jamendo.com/track/" + id)
