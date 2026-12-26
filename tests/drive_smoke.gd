extends SceneTree
# Run from an editor or export with an isolated OS home. Never modify a player save.
var game
var failures=0

func _initialize():
	exercise.call_deferred()

func check(value,label):
	if not value:
		failures+=1
		printerr("FAIL ",label)

func snap(label):
	for frame in 2:
		if RenderingServer.render_loop_enabled:
			await RenderingServer.frame_post_draw
		else:
			await process_frame
			RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("user://"+label+".png")

func playing_shuffle():
	for node in game.sound.get_children():
		if node.stream==game.sound.bank["shuffle"] and node.playing:
			return true
	return false

func exercise():
	var home=OS.get_environment("RACEITUP_QA_HOME")
	if not "qa-home" in home or not OS.get_user_data_dir().begins_with(home+"/"):
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	game.profile=load("res://src/profile.gd").new("user://qa-profile.json")
	root.add_child(game)
	game.smoke=true
	game.opts.view=1
	game.data.clock=11000
	game.data.slot=2
	game.home()
	await snap("newhome")
	game.opts.mute=true
	game.random_roam()
	check(not playing_shuffle(),"muted shuffle")
	await snap("draw")
	game.home()
	await process_frame
	check(game.page=="home","cancel")
	game.opts.mute=false
	game.random_roam()
	check(playing_shuffle(),"shuffle starts a card sound")
	var roll=game.shuffle
	while not roll.started:
		await process_frame
		if not RenderingServer.render_loop_enabled: RenderingServer.force_draw(false)
	await create_timer(1.25).timeout
	await snap("cards")
	var previous=roll.changes
	while not roll.locked: await process_frame
	check(roll.elapsed>=5 and roll.elapsed<5.25,"lock at 5")
	check(roll.changes>previous+3 and roll.changes>=30,"faster shuffle continues")
	check(game.sound.bank["shuffle"].get_length()>0.08,"paper sound sample")
	var selected=[roll.slot,roll.view,roll.route,roll.clock]
	print("LOCK ",roll.elapsed," seconds, ",roll.changes," deals ",selected)
	await snap("final")
	while game.page=="shuffle" and roll.elapsed<6.02: await process_frame
	await snap("pair")
	while game.page=="shuffle": await process_frame
	check(game.run.roam and game.run.random_drive and game.run.start==0,"instant free roam")
	check(game.active_slot==selected[0] and game.drive_view==selected[1] and game.route==selected[2],"selection survives")
	check(game.run.model==int(game.data.cars[game.active_slot].model),"saved vehicle")
	check(game.initial_clock==selected[3] and game.run.world==(selected[3]+game.run.elapsed)%36000,"random clock progresses")
	await snap("random")
	check(game.sound.backend=="FMOD" and game.sound.engine.playing,"FMOD engine active")
	print("Mixer ",game.sound.backend)
	check(game.dash.health==100 and game.dash.visible,"Random Free Roam starts at full health")
	check(game.hud.score.text=="0 pts" and game.hud.mirror.visible,"live HUD starts at zero with mirror")
	game.drive_view=1
	game.send_key(KEY_M,true)
	game.send_key(KEY_M,false)
	await snap("mirror-off")
	check(not game.hud.mirror.visible and not game.hud.frame.visible and not game.world.cockpit.mirror_mount.visible,"M hides mirror and mount")
	check(game.world.mirror.render_target_update_mode==SubViewport.UPDATE_DISABLED,"mirror rendering disabled")
	check(not game.Profile.new("user://qa-profile.json").data.options.mirror,"mirror preference saved")
	game.pause()
	game.send_key(KEY_M,true)
	game.send_key(KEY_M,false)
	await process_frame
	game.resume()
	await snap("mirror-on")
	check(game.hud.mirror.visible and game.world.cockpit.mirror_mount.visible,"M restores mirror from pause")
	var traffic=game.run.traffic[0]
	var old_number=game.world.others[0].plate_number
	game.run.recycle(traffic)
	game.send_key(KEY_W,true)
	for tick in 75: await physics_frame
	await snap("live-score")
	check(game.hud.score.text.to_int()>0 and game.hud.time.text.ends_with(" km"),"points and speed while moving")
	check(game.world.others[0].plate_number==traffic.number and traffic.number!=old_number,"recycled traffic updates plates")
	var points=game.run.score()
	game.change_view()
	game.leave(game.home)
	check(game.data.records.values()[0].score.value==points,"Free Roam score recorded")
	check(game.opts.view==1 and game.data.slot==2 and game.data.clock==11000,"ordinary preferences and clock preserved")
	game.mode=true
	game.tier=4
	game.route=0
	game.opts.view=2
	game.start()
	var r=game.run
	r.start=0
	r.world=9000
	r.base=75
	r.speed=75
	r.x=1.75
	var rival=r.traffic[0]
	rival.d=22
	rival.v=-18
	game.send_key(KEY_W,true)
	game.send_key(KEY_SHIFT,true)
	await snap("bonnet-approach")
	for tick in 64:
		await physics_frame
		if r.recovery: break
	check(r.health==0 and r.stats.hits==1 and r.recovery>0 and game.drive_view==2,"bonnet crash fires")
	print("BONNET hits=",r.stats.hits," d=",rival.d," recovery=",r.recovery)
	await snap("bonnet-hit")
	check(game.dash.health==0 and game.dash.visible,"Free Roam bonnet displays zero health")
	await create_timer(4.25).timeout
	check(r.health==100 and r.shield>0 and not r.recovery and r.speed>0 and not r.boost,"respawn and shield")
	await snap("protected")
	check(game.dash.health==100 and game.dash.visible,"HUD restored after recovery")
	print("DRIVE SMOKE failures=",failures)
	if failures: quit(1)
	else: game.shutdown()
