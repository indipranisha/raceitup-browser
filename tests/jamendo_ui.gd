extends SceneTree
func _initialize(): test.call_deferred()
func test():
	var game=load("res://main.tscn").instantiate()
	game.profile=load("res://src/profile.gd").new("user://jamendo-test-%d.json"%Time.get_ticks_usec())
	game.profile.data.player="Jamendo QA"
	game.profile.data.options.music=0
	game.profile.data.options.sound=0
	root.add_child(game)
	await process_frame
	game.settings()
	var found=false
	for node in game.ui.get_children():
		if node is Button and node.text=="Jamendo catalog":
			found=true
			node.pressed.emit()
			break
	var ok=found and game.page=="jamendo"
	game.jamendo.client_id="invalid&"
	game.jamendo.browse()
	ok=ok and game.jamendo.status.begins_with("Enter a valid") and not game.jamendo.busy
	game.jamendo.busy=true
	game.jamendo._received(HTTPRequest.RESULT_CANT_CONNECT,0,PackedStringArray(),PackedByteArray())
	ok=ok and not game.jamendo.busy and game.jamendo.status.begins_with("Jamendo unavailable")
	game.jamendo.busy=true
	game.jamendo._received(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),'{"headers":{"status":"success"},"results":[{"id":"12","name":"Test track","artist_name":"Test artist","license_ccurl":"https://creativecommons.org/licenses/by/4.0/"}]}'.to_utf8_buffer())
	ok=ok and not game.jamendo.busy and game.jamendo.tracks.size()==1
	game.settings()
	ok=ok and game.page=="settings" and game.prev_page!="jamendo"
	game.sound.shutdown()
	await game.sound.drain()
	game.free()
	print("Jamendo settings and offline behavior: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
