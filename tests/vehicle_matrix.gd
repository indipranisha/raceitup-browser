extends SceneTree
# Render the 27 saved body and tyre combinations in each view at night.
# Exercise full steering and braking without needing any real player's files.
const World=preload("res://src/world.gd")
const Car=preload("res://src/car.gd")
const Run=preload("res://src/run.gd")
const Profile=preload("res://src/profile.gd")
var count=0
var failures=0

func _initialize():
	exercise.call_deferred()

func check(ok,what):
	if not ok:
		printerr("Failed at case ",count," ",what)
		failures+=1

func exercise():
	root.size=Vector2i(960,540)
	var world=World.new()
	root.add_child(world)
	var storage="user://vehicle-qa-"+str(Time.get_ticks_usec())+".json"
	var profile=Profile.new(storage)
	for tyre in 3:
		for body in Car.TYPES.size():
			var d=Car.design(body)
			d.tyre=tyre
			d.name="ROAD"
			d.brand="NORTH"
			d.logo="initials"
			d.tint=3
			for part in range(1,Car.PARTS.size()):
				d.parts[Car.PARTS[part]]=Car.PALETTE[part]
			profile.data.cars[body]=d
		profile.save()
		var copy=Profile.new(storage)
		check(not copy.warning and not profile.warning,"profile warning")
		for body in Car.TYPES.size():
			var car=copy.data.cars[body]
			check(car.tyre==tyre and car.model==body and car.parts==profile.data.cars[body].parts,"saved parts")
			check(car.logo=="initials" and car.name=="ROAD" and car.tint==3,"saved customization")
			var r=Run.new(Profile.DEFAULTS,4,Run.COURSES[body%Run.COURSES.size()],true,26400,123,body)
			r.start=0
			r.distance=64
			r.prev_distance=64
			r.speed=72
			r.base=72
			r.previous_base=73
			r.transmission()
			r.boost_power=.92
			r.braking=true
			r.steer=1.0 if tyre!=1 else -1.0
			r.chassis.sample(r)
			r.direction=r.chassis.steer(r,r.steer)
			var mirror=SubViewport.new()
			mirror.size=Vector2i(360,96)
			root.add_child(mirror)
			world.driving(car,r,mirror)
			for side in [-1,1]:
				var doors=Car.DOORS[body]
				for half in 2:
					var depth=(doors[half]+doors[half+1])*world.car.length_z*0.5
					# The open-wheel car has low sidepods in place of doors.
					var height=world.car.rest_height+(.34 if body==6 else world.car.height*.46)
					var origin=world.car.to_global(Vector3(side*3,height,depth))
					var panel=world.car.panel_at(origin,-world.car.global_basis.x*side)
					check(panel==1+int(side>0)+2*half,"door selection %s %s %s"%[body,side,panel])
			for view in 5:
				for frame in 4:
					world.draw_race(r,view,1.0/60)
					if RenderingServer.render_loop_enabled:
						await RenderingServer.frame_post_draw
					else:
						await process_frame
						RenderingServer.force_draw(false)
				count+=1
				check(world.cam.current and world.cam.global_transform.is_finite(),"camera pose")
				check(world.cockpit.visible==(view==1) and world.hood.visible==(view==2),"camera layers")
				check(world.car.shell.visible==(view in [0,4]) and world.car.wheels.size()==4,"shell and wheels")
				check(world.car.lacquer.get_shader_parameter("brake") and world.car.beams[0].visible,"lights")
				for plume in world.car.exhaust:
					check(plume.visible==(view in [0,4]),"exhaust only in chase")
				if view==1:
					check(world.cockpit.grips.size()==2 and world.cockpit.gear.text=="4" and world.cockpit.display.text=="72","driver and console")
					for pointer in world.cockpit.needles:
						var screen=world.cam.unproject_position(pointer.global_position)/root.get_visible_rect().size
						check(screen.y>.5 and screen.y<.76 and screen.x>.15 and screen.x<.43,"visible dial centre")
				for i in world.car.wheels.size():
					var hub=world.car.wheels[i][0]
					var wheel=r.chassis.wheels[i]
					check(is_equal_approx(hub.rotation.y,-wheel.angle),"wheel steering")
					check(is_equal_approx(hub.position.y,world.car.radius+wheel.bump-wheel.compression),"wheel travel")
				if "--snapshots" in OS.get_cmdline_user_args():
					root.get_texture().get_image().save_png("user://night-%d-%d-%d.png"%[body,tyre,view])
			mirror.free()
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(storage+suffix): DirAccess.remove_absolute(storage+suffix)
	print("NIGHT MATRIX ",count," combinations, ",failures," failures")
	quit(1 if failures or count!=Car.TYPES.size()*15 else 0)
