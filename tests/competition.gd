extends SceneTree
const Field=preload("res://src/competition.gd")
const Profile=preload("res://src/profile.gd")
const Run=Field.Run
var failures=0
var checks=0
var timings=PackedInt64Array()

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func race(route=0,seed_value=352,skill=1,level=4,model=0):
	var opts=Profile.DEFAULTS.duplicate()
	opts.length_m=1000
	return Field.new(opts,level,route,9000,seed_value,model,skill,1)

func launch(f):
	for i in 180: f.step(true,false,0,false,true)
	check(f.ticks==0 and f.cars.all(func(r): return r.elapsed==0 and r.fuel==6000 and not r.start),"standing start")

func line_test(tied):
	var f=race()
	launch(f)
	for i in 2:
		var r=f.cars[i]
		r.x=-5.25+3.5*i
		r.base=210.
		r.speed=210.
		r.distance=r.finish_m-Run.Spec.LENGTH[r.model]-(.4 if tied or not i else .6)
	# Freeze launch delay and use the same base speed for both cars.
	f.brains[1].launch=0
	f.brains[1].gas=true
	f.brains[1].pace=2.
	f.step(true,false,0,false,false)
	var a=f.cars[0]
	var b=f.cars[1]
	check(a.finished and b.finished and a.finish_us<16667,"subtick crossing")
	check(f.place(0)==1 and f.place(1)==(1 if tied else 2),"photo finish")
	check(a.race_result.tie==(2 if tied else 1),"shared win")
	check(a.score()==1000,"points at line")
	return a

func save_test(r):
	var path="user://computer-test-%s.json"%Time.get_ticks_usec()
	var profile=Profile.new(path)
	check(profile.switch_player("First"),"first player")
	profile.begin_competition(r)
	profile.begin_competition(r)
	DirAccess.make_dir_absolute(path+".tmp")
	check(not profile.record(r).saved,"failed write")
	DirAccess.remove_absolute(path+".tmp")
	check(profile.record(r).saved,"retry")
	check(profile.switch_player("Other") and profile.data.competition.is_empty(),"separate records")
	check(profile.switch_player("First"),"restore player")
	var saved=Profile.new(path)
	var book=saved.data.competition
	check(book.finishes==1 and book.starts==1 and book.wins==1 and book.podiums==1,"idempotent results")
	check(book.bests[r.race_result.key].time==r.finish_us,"restore exact best time")
	check(not saved.data.stamps and not saved.data.records,"no campaign progress")
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)

func contact_test():
	var f=race(5)
	launch(f)
	var a=f.cars[0]
	var b=f.cars[1]
	a.x=1.75
	b.x=a.x
	a.prev_x=a.x
	b.prev_x=b.x
	a.prev_distance=Field.LAP-4.
	a.distance=Field.LAP-3.
	b.distance=Run.Spec.LENGTH[a.model]+Run.Spec.LENGTH[b.model]-3.4
	b.prev_distance=b.distance
	a.speed=216.
	for i in range(2,5): f.cars[i].distance=600.*i
	f.resolve()
	check(a.health<100 and b.health<100,"swept seam contact damages both")
	check(a.speed<216. and b.speed>0.,"mass impulse")
	a.crash()
	var t=f.ticks
	for tick in 240: f.step(true,false,0,false,false)
	check(f.ticks==t+240 and not a.recovery and a.health==100 and a.shield==300,"four second repair")
	for tick in 300: f.step(true,false,0,false,false)
	check(not a.shield,"five second shield")

func full_drive(route):
	var f=race(route,900+route,route%3,route%5,route)
	var r=f.cars[0]
	var models=[]
	for car in f.cars:
		check(not models.has(car.model),"unique model")
		models.append(car.model)
	var same=race(route,900+route,route%3,route%5,route)
	check(f.grid==same.grid and f.cars.size()==5 and r.traffic.size()==4,"repeatable five-car grid")
	launch(f)
	launch(same)
	for i in 11500:
		var started=Time.get_ticks_usec()
		f.step(true,false,0,false,i%1500<300)
		timings.append(Time.get_ticks_usec()-started)
		r.events.clear()
		if i<480:
			same.step(true,false,0,false,i%1500<300)
			if i==479:
				for j in 5:
					check(f.cars[j].distance==same.cars[j].distance and f.cars[j].x==same.cars[j].x,"repeatable position")
		if f.cars.all(func(q):return q.finished): break
	check(r.finished and f.closed and f.cars.all(func(q): return q.finished and q.finish_us>0),"all finish on "+Run.MAPS[route])
	check(r.race_result.place==f.rank,"place retained")
	if route==5: check(r.gates==10 and is_equal_approx(r.finish_m,TAU*420.),"outer ring and ten gates")
	for i in range(1,5):
		check(f.cars[f.order[i-1]].finish_us<=f.cars[f.order[i]].finish_us,"finish order")
	check(r.pickups.count<=(26 if route==5 else 10),"one claim per slot")

func _initialize():
	save_test(line_test(false))
	line_test(true)
	contact_test()
	safety_test()
	for route in 8: full_drive(route)
	timings.sort()
	print("Race + AI p95 ",timings[int(timings.size()*.95)]," us over ",timings.size()," physics steps")
	print("Computer race ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func safety_test():
	var f=race()
	launch(f)
	var a=f.cars[0]
	var b=f.cars[1]
	var brain=f.brains[1]
	check(brain.safe_distance(40.,0.,.76,0.)>brain.safe_distance(40.,0.,1.,0.),"wet stopping margin")
	for i in 5:
		var r=f.cars[i]
		r.distance=100.+i*100.
		r.prev_distance=r.distance
		r.speed=0.
	a.distance=b.distance
	a.prev_distance=b.distance
	a.x=b.x
	a.prev_x=b.x
	a.shield=1
	f.resolve()
	a.shield=0
	f.resolve()
	check(a.distance==b.distance and a.health==100,"overlap stays protected at expiry")
	a.distance-=30.
	a.prev_distance=a.distance
	f.resolve()
	check(not f.pairs[0].ghost,"protection clears after separation")
	a.distance=b.distance
	a.prev_distance=b.distance
	a.x=Run.LANES[1]
	b.x=Run.LANES[2]
	check(brain.space(f,b,1,true)==-INF,"no turn into occupied lane")
	var shared=a.pickups.placement(2,a.route)
	for r in [a,b]:
		r.prev_x=shared.x
		r.x=shared.x
		r.prev_distance=shared.y-.5
		r.distance=shared.y+.5
		r.speed=216.
		r.pickups.advance(r)
		r.pickups.advance(r)
		check(r.pickups.count==1,"independent pickup and no duplicate")
	var t=race(5)
	launch(t)
	var p=t.cars[0]
	p.distance=Field.LAP-.5
	p.gates=0
	t.step(true,false,0,false,false)
	check(not p.finished and not p.gates,"no finish with missing gates")
	var blocked=race()
	launch(blocked)
	for tick in 6500:
		blocked.step(false,false,0,false,false)
		if blocked.cars.slice(1).all(func(r):return r.finished): break
	check(blocked.rank==5 and not blocked.closed and blocked.cars.slice(1).all(func(r):return r.finished),"opponents can finish while player waits")
	for tick in 4000:
		blocked.step(true,false,0,false,false)
		if blocked.closed: break
	check(blocked.closed and blocked.rank==5,"player can finish last")
