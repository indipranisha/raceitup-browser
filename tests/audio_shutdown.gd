extends SceneTree
# Run with --verbose so CI can also check for leaks after SceneTree shutdown.
func _initialize():
	exercise.call_deferred()

func exercise():
	var sound=load("res://src/sound.gd").new()
	root.add_child(sound)
	sound.setup({"mute":false,"music":30,"sound":65},[])
	await create_timer(0.1).timeout
	var run=load("res://src/run.gd").new(load("res://src/profile.gd").DEFAULTS,4,6,true,0,23)
	run.start=0
	for route in [6,7,6]:
		run.route=route
		sound.drive(run)
		await process_frame
		if sound.ambience.stream!=sound.bank["candy" if route==6 else "park"] or not sound.ambience.playing:
			printerr("Missing fallback ambience ",route)
			quit(1)
			return
	sound.horn(1)
	sound.fx("shuffle")
	await create_timer(0.1).timeout
	if not sound.engine.playing or sound.get_child_count()<=8:
		quit(1)
		return
	var clips=[]
	for kind in sound.DRIVING:
		clips.append(weakref(sound.sample(kind)))
	sound.shutdown()
	sound.shutdown()
	sound.fx("hit")
	await sound.drain()
	if sound.get_child_count() or not sound.bank.is_empty() or clips.any(func(clip): return clip.get_ref()!=null):
		printerr("Audio survived shutdown")
		quit(1)
		return
	print("Audio shutdown passed")
	quit()
