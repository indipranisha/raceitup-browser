extends SceneTree
# Exercise the race input path, including key location and physical-only events.
var game
var failures=0

func _initialize():
	exercise.call_deferred()

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func key(code,pressed,location=KEY_LOCATION_UNSPECIFIED,physical=KEY_NONE,shift=false,echo=false):
	var event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=physical
	event.location=location
	event.pressed=pressed
	event.shift_pressed=shift
	event.echo=echo
	game._input(event)
	game._physics_process(1./60.)

func exercise():
	var path="user://nitrox-qa-%d.json"%Time.get_ticks_usec()
	game=load("res://main.tscn").instantiate()
	game.profile=load("res://src/profile.gd").new(path)
	game.profile.data.options.mute=true
	root.add_child(game)
	game.smoke=true
	game.start()
	if OS.has_feature("web"):
		# The browser builds scenery over multiple frames before accepting input.
		for frame in 160:
			if game.page=="race": break
			await process_frame
			RenderingServer.frame_post_draw.emit()
		if game.page!="race":
			printerr("FAIL browser drive did not start")
			quit(1)
			return
	var r=game.run
	r.start=0
	key(KEY_W,true)
	key(KEY_SHIFT,true,KEY_LOCATION_LEFT)
	check(r.boost and r.fuel<6000,"Left Shift after W")
	key(KEY_SHIFT,true,KEY_LOCATION_RIGHT)
	key(KEY_SHIFT,false,KEY_LOCATION_LEFT)
	check(r.boost,"Right Shift remains down")
	key(KEY_SHIFT,false,KEY_LOCATION_RIGHT)
	check(not r.boost and r.throttle,"release stops Nitrox, keeps throttle")
	key(KEY_NONE,true,KEY_LOCATION_LEFT,KEY_SHIFT)
	check(r.boost and not r.braking,"physical Left Shift")
	key(KEY_NONE,false,KEY_LOCATION_LEFT,KEY_SHIFT)
	check(not r.boost,"release physical Left Shift")
	key(KEY_SHIFT,true,KEY_LOCATION_LEFT)
	game.pause()
	game.resume()
	key(KEY_UP,true,KEY_LOCATION_UNSPECIFIED,KEY_UP,true)
	check(r.boost,"Shift held through resume then Up")
	key(KEY_SHIFT,false,KEY_LOCATION_LEFT)
	check(not r.boost,"release after resume")
	key(KEY_UP,false)
	key(KEY_W,true,KEY_LOCATION_UNSPECIFIED,KEY_W,true)
	check(r.boost,"Shift already held when pressing W")
	key(KEY_W,false)
	key(KEY_W,true)
	check(not r.boost,"no stale modifier on next acceleration")
	key(KEY_SHIFT,true,KEY_LOCATION_LEFT)
	key(KEY_SHIFT,false)
	check(not r.boost,"release without location")
	game.clear_controls()
	key(KEY_SHIFT,true,KEY_LOCATION_LEFT)
	key(KEY_W,true)
	check(r.boost,"Left Shift before W")
	r.crash()
	game._physics_process(1./60.)
	r.recovery=0
	key(KEY_W,true,KEY_LOCATION_UNSPECIFIED,KEY_W,true,true)
	check(not r.boost,"key repeat cannot restart boost after a crash")
	game.page="closing"
	game.sound.shutdown()
	await game.sound.drain()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("Nitrox input: ",failures," failures")
	quit(int(failures>0))
