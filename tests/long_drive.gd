extends SceneTree
# 60 minutes of simulation with sampled GPU frames. Use the installed game
# and --disable-render-loop. This is not a wall-clock frame rate benchmark.
func _initialize(): drive.call_deferred()

func drive():
	var folder=load("res://src/install_paths.gd").data_dir()
	var allowed=OS.get_environment("RACEITUP_TEST_DATA").replace("\\","/")
	if OS.has_feature("editor") or allowed.is_empty() or folder.to_lower()!=allowed.to_lower() or RenderingServer.render_loop_enabled:
		quit(2)
		return
	var stride=1800 if "--sparse" in OS.get_cmdline_user_args() else 60
	root.size=Vector2i(960,540)
	var game=load("res://main.tscn").instantiate()
	game.profile=load("res://src/profile.gd").new("user://long-drive-qa.json")
	root.add_child(game)
	game.smoke=true
	game.set_physics_process(false)
	game.set_process(false)
	game.opts.graphics=1
	game.opts.mirror=true
	game.opts.sound=5
	game.opts.music=4
	game.opts.mute=false
	game.data.slot=8
	game.tier=4
	game.route=7
	game.mode=true
	game.start()
	var r=game.run
	r.start=0
	var frames=0
	var low=INF
	var high=0.
	var wraps=0
	var previous_time=r.world
	var errors=0
	for tick in 216000:
		var steer=sin(tick*.009) if tick%1200<125 else 0.
		var reversing=tick%5400>5100
		r.step(not reversing,reversing,steer,false,tick%900<300)
		r.events.clear()
		if previous_time>r.world: wraps+=1
		previous_time=r.world
		if (tick+1)%stride: continue
		game.drive_view=int(tick/4500)%r.VIEWS.size()
		game.update_hud(1./60.)
		await process_frame
		RenderingServer.force_draw(false)
		var mem=Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.
		if tick>36000:
			low=minf(low,mem)
			high=maxf(high,mem)
		frames+=1
		if game.dash.health!=r.health or game.dash.route_line.size()<6 or not game.hud.mirror.visible or not game.world.cam.global_transform.is_finite(): errors+=1
		if mem>0 and tick%36000==stride-1: print("Sample ",tick,"  ",mem," MiB")
	if r.elapsed!=216000 or not r.stats.hits or wraps<3 or high-low>96 or game.sound.backend!="FMOD" or game.sound.ambience.stream!=game.sound.bank.park or not game.sound.ambience.channel.is_playing(): errors+=1
	if high>0: print("Static allocator range ",low," to ",high," MiB")
	print("Long drive ",r.elapsed," ticks, ",frames," frames, ",wraps," day wraps, ",r.stats.hits," contacts, failures ",errors)
	if errors: quit(1)
	else: game.shutdown()
