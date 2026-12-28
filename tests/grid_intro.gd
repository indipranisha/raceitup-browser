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
		var intro=game.grid_intro
		var w=game.world
		var state=game.field
		check(intro.cars.size()==4 and state.cars.size()==4 and state.pairs.size()==6,"only four cars")
		check(intro.clouds.size()==(8 if w.quality.tier==1 else 20),"smoke budget")
		for t in [.9,2.74,4.2,5.12,6.15]:
			intro.draw(game,t)
			await process_frame
			RenderingServer.force_draw(false)
			var frame=root.get_texture().get_image()
			if "--shots" in OS.get_cmdline_user_args():
				frame.save_jpg(folder+"/route%d-%s.jpg"%[route,t],.95)
			check(w.cam.transform.is_finite() and not w.cockpit.visible and not w.hood.visible,"camera pose")
			for lane in 4:
				var id=state.grid[lane]
				var r=state.cars[id]
				var car=intro.cars[id]
				check(car.visible and car.model==r.model and r.x==Run.LANES[lane],"lane and identity")
				check(r.nose()==0. and not r.elapsed and r.start==180,"clock and position")
				if t==5.12:
					var p=w.cam.unproject_position(car.position+Vector3.UP*.65)/Vector2(frame.get_size())
					check(p.x>.02 and p.x<.98 and p.y>.09 and p.y<.90,"four racers in final wide shot "+str(route)+" "+str(p))
		game.end_intro()
		check(not game.grid_intro and game.page=="race" and game.drive_view==route%5,"selected view")
		check(w.cockpit.visible==(route%5==1) and w.hood.visible==(route%5==2),"camera restored")
		check(not is_instance_valid(intro.fill) and intro.clouds.all(func(c):return not is_instance_valid(c[0])),"release temporary effects")
		game.home()
	game.sound.shutdown()
	await game.sound.drain()
	print("Grid intro 8 routes, 40 frames, ",failures," failures")
	quit(int(failures>0))
