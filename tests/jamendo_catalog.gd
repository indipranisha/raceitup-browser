extends SceneTree
const Catalog = preload("res://src/jamendo_catalog.gd")
func _initialize():
	var ok = true
	ok = ok and Catalog.valid_id("valid_123") and not Catalog.valid_id("a&secret=x")
	var sample = {"headers":{"status":"success"},"results":[{"id":"123","name":"Test","artist_name":"Artist","license_ccurl":"https://creativecommons.org/licenses/by/4.0/","audio":"https://example.invalid/audio.mp3"},{"id":"123","name":"Duplicate","artist_name":"Artist"},{"id":"../../bad","name":"Bad","artist_name":"Artist"},{"id":"456","name":"Second","artist_name":"Other","license_ccurl":"https://example.invalid/"}]}
	var tracks = Catalog.parse_catalog(JSON.stringify(sample).to_utf8_buffer())
	ok = ok and tracks.size()==2
	if tracks.size()==2:
		ok = ok and tracks[0].name=="Test" and not tracks[0].has("audio") and tracks[1].license_url==""
	ok = ok and Catalog.parse_catalog("not JSON".to_utf8_buffer()).is_empty()
	ok = ok and Catalog.parse_catalog('{"headers":{"status":"failed"},"results":[]}'.to_utf8_buffer()).is_empty()
	# Sanitized shape from the successful live catalog response. No media URLs.
	var live_shape={"headers":{"status":"success","code":0,"results_count":1},"results":[{"id":"23560","name":"Hyper Threading","artist_name":"Zeropage","license_ccurl":"http://creativecommons.org/licenses/by/3.0/","duration":262}]}
	var live_tracks=Catalog.parse_catalog(JSON.stringify(live_shape).to_utf8_buffer())
	ok = ok and live_tracks.size()==1
	if live_tracks.size()==1:
		ok = ok and Catalog.license_label(live_tracks[0].license_url)=="CC BY 3.0"
	ok = ok and Catalog.license_label("https://creativecommons.org/not-a-license")=="License: see Jamendo"
	print("Jamendo metadata tests: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
