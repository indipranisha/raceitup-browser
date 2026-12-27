extends SceneTree
# Run with a real renderer after importing the project. No player save is opened.
const World=preload("res://src/world.gd")
const Car=preload("res://src/car.gd")
const Run=preload("res://src/run.gd")
const Profile=preload("res://src/profile.gd")
var failures=0
var frames=0

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func _initialize():
	exercise.call_deferred()

func exercise():
	# Hosted software renderers still step the whole drive and check the
	# same 70 images. Render the first and last tick of each camera change.
	var sample_frames="--sample-frames" in OS.get_cmdline_user_args()
	var world=World.new()
	root.size=Vector2i(960,540)
	root.add_child(world)
	for course in Run.COURSES:
		var name=Run.MAPS[course]
		check(load("res://assets/route%d.jpg"%course) is Texture2D,name+" selector")
		var mirror=SubViewport.new()
		root.add_child(mirror)
		var r=Run.new(Profile.DEFAULTS,4,course,true,0,191)
		r.start=0
		r.opts.graphics=3
		world.driving(Car.design(1),r,mirror)
		check(not r.tour and world.track.size()==World.BLOCKS,name+" circuit")
		for high in [true,false]:
			world.configure(3 if high else 1)
			r.world=9600 if high else 26900
			r.lamps=not high
			r.opts.reduced=not high
			var signatures=[]
			for view in 5:
				# Cross a group boundary in both directions, including a recycled lap.
				r.distance=[19.,161.,559.,561.,770.][view]
				r.prev_distance=r.distance
				r.base=90 if view!=3 else -12
				for tick in 9:
					r.step(view!=3,view==3,0.,false,false)
					world.draw_race(r,view,1./60)
					# Draw explicitly so an occluded test window cannot stall the suite.
					await process_frame
					if not sample_frames or tick==0 or tick==8:
						RenderingServer.force_draw()
				check(world.cockpit.visible==(view==1) and world.hood.visible==(view==2),name+" camera layers")
				var frame=root.get_texture().get_image()
				check(frame!=null and not frame.is_empty(),name+" frame")
				if frame==null or frame.is_empty(): continue
				frame.resize(40,24,Image.INTERPOLATE_BILINEAR)
				var colors={}
				for y in 24:
					for x in 40: colors[frame.get_pixel(x,y).to_rgba32()]=1
				var signature=hash(frame.get_data())
				check(colors.size()>20 and signature not in signatures,name+" distinct views")
				signatures.append(signature)
				frames+=1
			if course==4:
				check(world.routes.drifts[0].visible==high,"snow disabled on Low and reduced motion")
			if course==7:
				# Select the first coaster and check ride motion without moving traffic.
				r.distance=80
				r.prev_distance=80
				world.draw_race(r,0,0)
				var park=world.routes.park
				var train=park.trains[0]
				var first=train.get_child(0)
				world.routes.animate(0.,r.opts.reduced,world.quality.tier)
				var start=first.position
				for step in 901:
					world.routes.animate(step/60.,r.opts.reduced,world.quality.tier)
					for i in train.get_child_count():
						var p=train.get_child(i).position
						check(p.is_finite() and p.y>6.5,"overhead clearance")
						if i: check(p.distance_to(train.get_child(i-1).position)>2.62,"train spacing")
					if step==150: check((start.distance_to(first.position)>1.)==high,"ride motion preference")
				check(start.distance_to(first.position)<.01,"coaster loop")
		mirror.free()
		print(name," complete")
	world.free()
	print("Course frames ",frames,", failures ",failures)
	quit(int(failures>0))
