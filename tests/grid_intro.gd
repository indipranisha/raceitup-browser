extends SceneTree
# Render the same live lineup used for the countdown, across all routes.
const Run=preload("res://src/run.gd")
var failures=0

func _initialize(): test.call_deferred()

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func test():
	var folder=OS.get_environment("RACEITUP_QA_HOME")
	if "qa-home" not in folder or not OS.get_user_data_dir().begins_with(folder+"/"):
		quit(2)
		return
	root.size=Vector2i(1280,720)
	var game=load("res://main.tscn").instantiate()
	game.profile=load("res://src/profile.gd").new("user://intro-test.json")
	game.profile.data.player="Preview"
	game.profile.data.options.mute=true
	root.add_child(game)
	game.smoke=true
	game.set_physics_process(false)
	game.set_process(false)
	for route in 8:
		game.opts.graphics=1+route%3
		game.opts.view=route%5
		game.race_menu.day=1+route%2
		game.race_menu.slot=8-route
		game.race_menu.seed_value=21776+route
		game.route=route
		game.start_computer()
		await wait_for_launch(game)
		var intro=game.grid_intro
		var w=game.world
		var state=game.field
		check(intro.cars.size()==4 and state.cars.size()==4 and state.pairs.size()==6,"only four cars")
		check(intro.clouds.size()==(8 if w.quality.tier==1 else 20),"smoke budget")
		check(game.sound.grid_mix and intro.cues.is_empty(),"muted entrance")
		check((intro.grade!=null)==(w.quality.tier>1),"quality budget")
		var shots=[]
		for t in [.65,1.7,2.74,3.9,4.55,5.12,6.15]:
			intro.draw(game,t)
			if not intro.cut in shots: shots.append(intro.cut)
			await process_frame
			if "--shots" in OS.get_cmdline_user_args():
				RenderingServer.force_draw(false)
				var frame=root.get_texture().get_image()
				frame.save_jpg(folder+"/route%d-%s.jpg"%[route,t],.95)
			check(w.cam.transform.is_finite() and not w.cockpit.visible and not w.hood.visible,"camera pose")
			for lane in 4:
				var id=state.grid[lane]
				var r=state.cars[id]
				var car=intro.cars[id]
				check(car.visible and car.model==r.model and r.x==Run.LANES[lane],"lane and identity")
				check(r.nose()==0. and not r.elapsed and r.start==180,"clock and position")
				if t==5.12:
					var p=w.cam.unproject_position(car.position+Vector3.UP*.65)/root.get_visible_rect().size
					check(p.x>.02 and p.x<.98 and p.y>.09 and p.y<.90,"four racers in final wide shot "+str(route)+" "+str(p))
		check(shots==[0,1,2,3,4,5],"all six shots")
		game.end_intro()
		check(not game.sound.grid_mix and not is_instance_valid(intro.rim),"restore audio and lighting")
		check(not intro.road.get_shader_parameter("grid") and not w.sky.get_shader_parameter("grid"),"restore sky and road")
		check(not game.grid_intro and game.page=="race" and game.drive_view==route%5,"selected view")
		check(w.cockpit.visible==(route%5==1) and w.hood.visible==(route%5==2),"camera restored")
		check(not is_instance_valid(intro.fill) and intro.clouds.all(func(c):return not is_instance_valid(c[0])),"release temporary effects")
		game.home()
	# Skip during the wheel shot, with a live engine and shift cue.
	game.opts.mute=false
	game.opts.sound=1
	game.race_menu.slot=5
	game.start_computer()
	await wait_for_launch(game)
	var first=game.grid_intro
	check(game.sound.growl_length>0. and first.cues.size()==1 and is_instance_valid(first.pack_motor),"opening sound")
	game.end_intro()
	check(first.pack_motor.is_queued_for_deletion(),"release pack engine")
	check(not game.sound.grid_mix and game.page=="race" and not is_instance_valid(first.liner),"skip to race")
	game.home()
	game.opts.reduced=true
	game.start_computer()
	await wait_for_launch(game)
	var still=game.grid_intro
	var camera=game.world.cam.transform
	still.draw(game,1.)
	check(not still.grade and still.clouds.is_empty() and still.cues.is_empty(),"quiet grid")
	check(camera.is_equal_approx(game.world.cam.transform),"steady camera")
	for i in 17: game._process(.1)
	check(game.page=="race" and game.run.start==180,"short intro ends at countdown")
	game.home()
	game.sound.shutdown()
	await game.sound.drain()
	print("Grid intro 8 routes, 56 frames, ",failures," failures")
	quit(int(failures>0))

func wait_for_launch(scene):
	for frame in 160:
		if scene.page!="loading": return
		await process_frame
		if DisplayServer.get_name()=="headless": RenderingServer.frame_post_draw.emit()
	check(false,"scenery loading timed out")
