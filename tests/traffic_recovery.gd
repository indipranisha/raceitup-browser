extends SceneTree
# Exercise the same fixed-tick driving model in the desktop and web projects.
const Field=preload("res://src/competition.gd")
const Profile=preload("res://src/profile.gd")
const Run=Field.Run
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func race_rejoin(route):
	var f=Field.new(Profile.DEFAULTS,4,route,9000,11,0,2,0)
	var a=f.cars[0]
	var b=f.cars[1]
	for car in f.cars:
		car.start=0
		car.distance=200.
		car.prev_distance=200.
		car.forming=false
	a.last_safe=Run.LANES[3]
	f.rejoin(a)
	check(a.last_safe==a.x,"clear lane remains available")
	a.crash()
	for tick in 120: f.step(false,false,0.,false,false)
	check(a.health==100 and a.recovery==120 and a.x==a.prev_x,"no lateral sweep across repair")
	var lane=a.x
	for tick in 120: f.step(false,false,0.,false,false)
	check(a.shield==300 and a.x==lane,"stay in a clear lane at Go")
	if route==5: check(absf(a.tour.pos.length()-Run.Tour.R-a.x)<.002,"ring position on restart")
	b.base=180.
	b.speed=180.
	b.x=a.x
	b.distance=a.distance-25.
	b.elapsed=500
	var brain=f.brains[1]
	brain.reset_lane(Run.LANES.find(b.x))
	a.shield=100
	brain.decide(f,b)
	check(brain.brake and not brain.nitro,"brake before a returning car becomes solid")
	check(brain.space(f,b,brain.lane,true)==-INF,"do not reserve a returning driver's gap")
	brain.reset_lane(1)
	check(not brain.brake and not brain.gas and brain.steer==0.,"discard stale recovery input")
	a.opts.assist=true
	b.distance=a.distance+20.
	b.speed=0.
	b.shield=60
	a.speed=150.
	f.assist(a)
	check(a.safe_cap<150.,"assist anticipates shield expiry")

func escape(route,id,side,position):
	var r=Run.new(Profile.DEFAULTS,4,route,true,0,136,id)
	r.start=0
	r.distance=position
	r.prev_distance=position
	r.base=210.
	r.speed=270.
	r.boost_ramp=1.
	r.boost_power=1.
	r.x=Run.LANES[0 if side>0 else 1]
	var lead=r.traffic[1]
	lead.d=86.
	lead.x=r.x
	lead.v=16.
	lead.lane=0 if side>0 else 1
	lead.to=lead.lane
	# Keep a second car in the escape lane, staggered by a full boost gap.
	var staggered=r.traffic[3]
	staggered.lane=lead.lane ^ 1
	staggered.to=staggered.lane
	staggered.x=Run.LANES[staggered.lane]
	staggered.v=lead.v
	staggered.d=lead.d+r.traffic_spacing(true)+12.
	r.traffic=[lead,staggered]
	check(not r.open_lane(lead),"no cut-in on approach")
	var target=r.x+side*3.5
	# Allow 20 ticks to react, then actually steer past the obstacle.
	for tick in 105:
		var turn=side if tick>=20 and (target-r.x)*side>.36 else 0
		r.step(true,false,turn,false,true)
	check(r.stats.hits==0 and lead.d<0. and r.x<0.,"escape %d/%d/%d at %.1f"%[route,id,side,position])
	check(r.traffic_spacing(true)>=82. and r.traffic_spacing(false)>=110.,"boost spacing")
	r.shield=1
	r.speed=160.
	r.base=140.
	r.boost=true
	r.throttle=true
	r.chassis.lateral=0.
	lead.x=r.x
	lead.d=43.
	lead.velocity=15.
	check(r.shield_conflict(lead),"include rising boost in shield exit")
	lead.x=r.x+side*3.5
	check(not r.shield_conflict(lead),"keep adjacent lane populated")
	r.chassis.lateral=side*5.
	check(r.shield_conflict(lead),"reserve swept exit lane")
	r.crash()
	check(not r.recovery,"shield still prevents damage")
	r.shield=0
	r.crash()
	for tick in 240: r.step(true,false,0.,false,true)
	check(r.health==100 and r.shield==300 and r.speed==0. and r.x<0.,"safe repaired launch")

func _initialize():
	for route in Run.MAPS.size(): race_rejoin(route)
	for route in Run.COURSES:
		for id in Run.Spec.FILES.size():
			for side in [-1,1]:
				# Original approach, crest, trough and a later road bend.
				for position in [55.,24.*PI,72.*PI,608.]:
					escape(route,id,side,position)
	print("Traffic and recovery ",checks," checks, ",failures," failures")
	quit(int(failures>0))
