extends SceneTree
# Run the packaged game with --disable-render-loop in a disposable QA home.
var failures=0

func _initialize(): exercise.call_deferred()

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func frame():
	await process_frame
	RenderingServer.force_draw(false)

func spark_pixels(sparks):
	await frame()
	var on=root.get_texture().get_image()
	sparks.visible=false
	await frame()
	var off=root.get_texture().get_image()
	sparks.visible=true
	var hot=0
	for y in range(on.get_height()/3,on.get_height()):
		for x in range(on.get_width()/2,on.get_width()*3/4):
			if on.get_pixel(x,y).r-off.get_pixel(x,y).r>.12: hot+=1
	return hot

func exercise():
	var home=OS.get_environment("RACEITUP_QA_HOME")
	var local="qa-home" in home and OS.get_executable_path().begins_with(home+"/") and OS.get_user_data_dir().begins_with(home+"/")
	var allowed=OS.get_environment("RACEITUP_TEST_DATA").replace("\\","/").to_lower()
	var hosted=OS.get_environment("RUNNER_ENVIRONMENT")=="github-hosted" and OS.get_environment("GITHUB_ACTIONS")=="true" and allowed==load("res://src/install_paths.gd").data_dir().to_lower()
	if OS.has_feature("editor") or not (local or hosted):
		quit(2)
		return
	if hosted: root.size=Vector2i(960,540)
	var game=load("res://main.tscn").instantiate()
	game.profile=load("res://src/profile.gd").new("user://contact-qa.json")
	root.add_child(game)
	game.smoke=true
	game.set_physics_process(false)
	game.opts.mute=true
	game.opts.hints=false
	game.opts.graphics=3
	game.opts.view=0
	game.opts.blur=false
	game.data.slot=8
	game.data.cars[8].body="#da3c23"
	game.tier=4
	game.route=0
	game.mode=false
	game.start()
	var r=game.run
	r.start=0
	r.elapsed=900
	r.world=23100
	r.distance=435
	r.x=-4.
	r.base=137.
	r.steer=1.
	var rival=r.traffic[0]
	rival.x=r.x+2.02
	rival.d=1.
	rival.v=26.
	var sparks=game.world.sparks
	# Inspect the scrape before the cars deflect apart.
	for tick in 6:
		r.step(true,false,1,false,false)
		if r.damage_tick==r.elapsed:
			check(r.speed<r.previous_base and r.speed>120.,"speed drops on scrape tick")
		game.update_hud(0)
		if not hosted or tick%6==5: await frame()
	check(r.health<100 and game.dash.health==r.health and r.speed>120. and not r.recovery,"HUD shows damage without a stop")
	check(game.dash.recent_loss==100-r.health,"first scrape shows the percentage lost")
	check(game.world.car.lacquer.get_shader_parameter("damaged") and r.chassis.dents[1].w>0,"right panel deformation")
	check(sparks.visible and sparks.bursts[0].item.visible,"visible scrape")
	root.get_texture().get_image().save_png("user://brush.png")
	# Freeze camera and simulation while comparing the colour buffers.
	game.set_process(false)
	game.update_hud(0)
	var hot=await spark_pixels(sparks)
	check(hot>8,"rendered spark pixels")
	check(game.dash.road==r and game.dash.route_line.size()>6,"live circuit map")
	check(game.dash.map_point(25.).y<game.dash.map_point(0.).y,"traffic ahead projects up")
	for view in 4:
		game.drive_view=view
		game.update_hud(0)
		await frame()
		var screen=root.get_texture().get_image()
		var point=game.dash.map_point(0,r.x)*Vector2(screen.get_size())/Vector2(1280,720)
		var arrow=screen.get_pixelv(Vector2i(point))
		check(arrow.b>.8 and arrow.g>.6 and arrow.r<.25,"player arrow in camera "+str(view))
		check(game.dash.health==r.health and game.dash.visible,"health in camera "+str(view))
	r.opts.reduced=true
	game.drive_view=0
	game.world.configure(1)
	game.update_hud(0)
	check(sparks.visible and sparks.bursts[0].item.material_override.get_shader_parameter("steady") and game.dash.recent_loss==0,"steady reduced-motion contact")
	check(sparks.bursts[0].item.multimesh.visible_instance_count==18,"low graphics budget")
	var steady=await spark_pixels(sparks)
	check(steady>8,"reduced-motion spark pixels on low graphics")
	r.opts.reduced=false
	rival.x=r.x
	rival.v=-26.
	rival.d=r.Spec.LENGTH[r.model]+r.Spec.LENGTH[rival.model]+.1
	r.step(true,false,0,false,false)
	game.update_hud(0)
	check(game.dash.health==0 and game.dash.recent_loss==0 and sparks.visible and game.hud.notice.visible,"impact sparks at the start of repair")
	for tick in r.SPARK_TICKS: r.step(false,false,0,false,false)
	game.update_hud(0)
	check(not sparks.visible and r.health==0,"sparks fade during repair")
	for tick in 120-r.SPARK_TICKS: r.step(false,false,0,false,false)
	game.update_hud(0)
	check(game.dash.health==100 and r.recovery==120,"restored at countdown")
	check(not game.world.car.lacquer.get_shader_parameter("damaged"),"body restored with health")
	print("Damage display, ",hot," bright pixels, ",steady," reduced-motion pixels, ",failures," failures")
	if failures: quit(1)
	else: game.shutdown()
