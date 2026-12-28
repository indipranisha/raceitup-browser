extends SceneTree
# Run with an isolated QA home, a real renderer and --max-fps 30, 60 or 120.
# Compare the REPLAY lines across runs. Physical display limits may reduce FPS.
var game
var step_us=PackedInt64Array()
var frame_us=PackedInt64Array()
var last_frame=0
var tick=0
var ending=false
var mirror_frames=0

func _initialize():
	boot.call_deferred()

func boot():
	var folder=OS.get_environment("RACEITUP_QA_HOME")
	if "qa-home" not in folder or not OS.get_user_data_dir().begins_with(folder+"/"):
		quit(2)
		return
	root.size=Vector2i(1920,1080)
	game=load("res://main.tscn").instantiate()
	game.profile=load("res://src/profile.gd").new("user://replay-%d.json"%Time.get_ticks_usec())
	var data=game.profile.data
	data.options.mute=false
	data.options.sound=1
	data.options.music=1
	data.options.length_m=1000
	data.options.graphics=1 if "--low" in OS.get_cmdline_user_args() else 3
	data.options.mirror=true
	data.player="Replay"
	data.unlocked=4
	root.add_child(game)
	game.smoke=true
	game.set_physics_process(false)
	game.drive_menu()
	game.race_menu.open(game)
	game.race_menu.seed_value=53123
	game.race_menu.skill=2
	game.race_menu.day=2
	game.route=6
	game.tier=4
	game.start_computer()
	game.end_intro() # Replay benchmarks start at the countdown.
	game.drive_view=0
	print("GPU ",RenderingServer.get_video_adapter_name()," ",root.size," ",game.sound.backend)
	last_frame=Time.get_ticks_usec()

func _physics_process(_dt):
	if not game or ending: return false
	if game.page=="race":
		game.keys[KEY_W]=true
		for key in [KEY_SHIFT,KEY_A,KEY_SPACE]: game.keys.erase(key)
		if tick>=316 and tick<600: game.keys[KEY_SHIFT]=true
		if tick>=420 and tick<450: game.keys[KEY_A]=true
		if tick>=725 and tick<753: game.keys[KEY_SPACE]=true
		if tick in [208,408,608,808]: game.drive_view+=1
	var start=Time.get_ticks_usec()
	game._physics_process(1./60.)
	tick+=1
	step_us.append(Time.get_ticks_usec()-start)
	if game.page=="computer_results" and game.field.cars.all(func(c):return c.finished):
		ending=true
		finish.call_deferred()
	if tick>7000:
		printerr("FAIL race timeout")
		quit(1)
	return false

func _process(_dt):
	if not game or ending: return false
	var now=Time.get_ticks_usec()
	if game.page=="race" and tick>60:
		if game.world.quality.mirror_due: mirror_frames+=1
		frame_us.append(now-last_frame)
	last_frame=now
	return false

func finish():
	step_us.sort()
	frame_us.sort()
	var field=game.field
	print("REPLAY ",field.order," finish ",field.cars.map(func(c):return c.finish_us)," ticks ",tick)
	var duration=0.
	for dt in frame_us: duration+=dt*.000001
	if duration>0:
		print("%.1f fps, %.1f mirror fps, p95 frame %.2f ms, p95 physics %d us"%[
			frame_us.size()/duration,mirror_frames/duration,frame_us[int(frame_us.size()*.95)]*.001,step_us[int(step_us.size()*.95)]])
	await stop_game(duration<=0. or mirror_frames==0)

func stop_game(failed):
	game.sound.shutdown()
	await game.sound.drain()
	quit(int(failed))
