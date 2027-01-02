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
	for i in range(2,4): f.cars[i].distance=600.*i
	f.resolve()
	check(a.health<100 and b.health<100,"swept seam contact damages both")
	check(a.scrape_tick==a.elapsed and b.scrape_tick==b.elapsed,"bumper effects on both entrants")
	check(a.scrape_point.z<0 and b.scrape_point.z>0,"contact stays on struck bumper")
	check(a.speed<216. and b.speed>0.,"mass impulse")
	f.snapshot()
	var snapshot=a.traffic[0]
	check(snapshot.damaged and snapshot.dents[3].w>0.,"rival rear panel damage")
	b.chassis.repair()
	b.health=100
	f.snapshot()
	check(not snapshot.damaged and snapshot.dents[3].w==0.,"rival repair clears panel")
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
	check(f.grid==same.grid and f.cars.size()==4 and r.traffic.size()==3,"repeatable four-car grid")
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
				for j in 4:
					check(f.cars[j].distance==same.cars[j].distance and f.cars[j].x==same.cars[j].x,"repeatable position")
		if f.cars.all(func(q):return q.finished): break
	check(r.finished and f.closed and f.cars.all(func(q): return q.finished and q.finish_us>0),"all finish on "+Run.MAPS[route])
	check(r.race_result.place==f.rank,"place retained")
	if route==5: check(r.gates==10 and is_equal_approx(r.finish_m,TAU*420.),"outer ring and ten gates")
	for i in range(1,4):
		check(f.cars[f.order[i-1]].finish_us<=f.cars[f.order[i]].finish_us,"finish order")
	check(r.pickups.count<=(26 if route==5 else 10),"one claim per slot")

func marked_exits():
	for route in 8:
		var left=race(route,6630)
		var right=race(route,6631)
		var same=race(route,6630)
		for cell in range(2,9):
			var lane=left.cars[0].pickups.exit_lane(route,cell)
			check(lane+right.cars[0].pickups.exit_lane(route,cell)==3,"mirror the exit chain")
			check(same.cars[0].pickups.placement(cell,route)==left.cars[0].pickups.placement(cell,route),"same pickups on rematch")
			for r in left.cars:
				r.distance=cell*100.+50.
				check(r.line_lane()==lane and r.pickups.placement(cell,route).x==Run.LANES[lane],"matching pickups, HUD and rival targets")
				for i in 4:
					r.x=Run.LANES[i]
					var expected=1. if i==lane else 1.-r.line_drag
					check(is_equal_approx(r.line_factor(),expected),"same exit rule for every driver and lane")
		var solo=Run.new(Profile.DEFAULTS.duplicate(),4,route,false,9000,6630)
		solo.distance=250.
		check(not solo.pickups.racing and solo.line_factor()==1.,"Solo pace unaffected")

func fixed_pace():
	for skill in 3:
		var f=race(0,21372,skill)
		var other=race(0,21372,skill,4,8)
		var original=[]
		for i in range(1,4):
			original.append(f.brains[i].pace)
			check(f.brains[i].pace==other.brains[i].pace,"pace independent of player car")
		launch(f)
		for t in 360: f.step(true,false,0.,false,t>180)
		for i in range(1,4):
			check(f.brains[i].pace==original[i-1],"keep the pre-race pace through the opening sector")

func _initialize():
	fixed_pace()
	marked_exits()
	fairness_test()
	pack_contact_test()
	pass_cue_test()
	grid_test()
	passing_test()
	replay_test()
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
	for i in 4:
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
	check(blocked.rank==4 and not blocked.closed and blocked.cars.slice(1).all(func(r):return r.finished),"opponents can finish while player waits")
	for tick in 4000:
		blocked.step(true,false,0,false,false)
		if blocked.closed: break
	check(blocked.closed and blocked.rank==4,"player can finish last")

func grid_test():
	var seen={}
	for seed_id in 48:
		var f=race(seed_id%8,5300+seed_id,seed_id%3,seed_id%5,seed_id%9)
		seen[f.rank]=true
		var clean=true
		for i in 4:
			var r=f.cars[f.grid[i]]
			clean=clean and r.x==Run.LANES[i] and (not r.entrant or f.brains[r.entrant].lane==i)
			clean=clean and is_zero_approx(r.nose()) and not r.speed
			clean=clean and absf(r.x)+Run.Spec.WIDTH[r.model]<7.
			for j in i:
				var other=f.cars[f.grid[j]]
				clean=clean and absf(r.x-other.x)>Run.Spec.WIDTH[r.model]+Run.Spec.WIDTH[other.model]+.4
		check(clean,"unobstructed start paths "+str(seed_id))
		if seed_id<12:
			f.cars[0].opts.assist=true
			for tick in 480: f.step(true,false,0,false,tick>320)
			check(f.cars.all(func(r):return r.stats.hits==0 and r.distance>0),"clean assisted launch "+str(seed_id))
	check(seen.size()==4,"all four player positions reachable")
	# Put the same driver first and fourth on the timing list. With equal
	# travel distance the label cannot affect control, contact or timing.
	for route in 8:
		for difficulty in 3:
			compare_slots(route,difficulty)

func compare_slots(route,difficulty):
	var seed_value=15020+route+8*difficulty
	var first=race(route,seed_value,difficulty,route%5,route)
	var fourth=race(route,seed_value,difficulty,route%5,route)
	for f in [first,fourth]:
		f.grid.erase(0)
		f.grid.insert(0 if f==first else 3,0)
		f.order=f.grid.duplicate()
		f.rank=f.place(0)
		f.cars[0].race_result.slot=f.rank
		f.confirmed_rank=f.rank
		f.pending_rank=f.rank
	var scenario=Run.MAPS[route]+" / "+Field.LEVELS[difficulty]
	check(first.rank==1 and fourth.rank==4,"P1 and P4 start order on "+scenario)
	for tick in 12000:
		for f in [first,fourth]:
			f.step(tick>215,false,0.,false,tick%1560>1300)
		if first.closed or fourth.closed: break
	check(first.closed and fourth.closed and first.rank==fourth.rank and
		first.cars[0].finish_us==fourth.cars[0].finish_us,
		"equal place and time under identical inputs from P1 and P4 on "+scenario)

func pack():
	var f=race(2,48,2)
	launch(f)
	for i in 4:
		var r=f.cars[i]
		r.forming=false
		r.distance=100.+i*100.
		r.elapsed=600
		r.speed=120.
		r.base=120.
		r.x=Run.LANES[1]
		if i: f.brains[i].reset_lane(1)
	return f

func passing_test():
	var f=pack()
	var a=f.cars[1]
	var b=f.brains[1]
	var human=f.cars[0]
	human.distance=a.distance+25.
	human.speed=78.
	var rear=f.cars[2]
	rear.x=Run.LANES[0]
	f.brains[2].reset_lane(0)
	rear.distance=a.distance-28.
	rear.speed=240.
	check(b.space(f,a,0,true)==-INF,"reject fast approaching rear car")
	var right=f.cars[3]
	right.x=Run.LANES[3]
	right.distance=a.distance
	f.brains[3].reset_lane(3)
	f.brains[3].target=2
	check(b.space(f,a,2,true)==-INF,"honour prior claim on middle lane")
	b.decide(f,a)
	check(b.brake and not b.nitro and b.target==1,"brake behind a slower car when boxed in")
	right.distance+=280.
	b.plan(f,a)
	b.ignored=false
	check(b.indicate()==2 and b.target==1,"signal before leaving lane")
	a.elapsed+=b.reaction
	b.plan(f,a)
	check(b.target==2,"commit to open passing lane")
	right.distance=a.distance-1.
	right.x=Run.LANES[2]
	f.brains[3].reset_lane(2)
	human.distance+=200.
	b.decide(f,a)
	check(b.target==1 and b.wait>0,"abort when the passing lane closes")
	human.x=Run.LANES[0]
	human.chassis.lateral=6.
	human.distance=a.distance+18.
	b.decide(f,a)
	check(b.brake and not b.gas,"anticipate cut-in before lanes overlap")
	human.chassis.lateral=0.
	b.decide(f,a)
	check(not b.brake,"parallel car in another lane")
	f=pack()
	a=f.cars[1]
	b=f.brains[1]
	f.cars[0].distance=a.distance+45.
	f.cars[0].speed=72.
	f.cars[0].base=72.
	for i in range(2,4): f.cars[i].finished=true
	for tick in 360:
		f.step(false,false,0,false,false)
		if a.nose()>f.cars[0].nose()+6.: break
	check(a.nose()>f.cars[0].nose()+6. and a.stats.hits==0 and f.cars[0].stats.hits==0,"complete a clean pass")
	b.stalled=250
	b.wait=55
	b.nitro=true
	f.rejoin(a)
	check(not b.stalled and not b.wait and not b.nitro and b.lane==b.target,"fresh plan on rejoin")
	check(absf(a.last_safe-f.cars[0].x)>2.5,"respawn away from occupied lane")

func replay_test():
	# Same input tape delivered in 2, 1 or alternating 0/1 fixed steps per render.
	var tape=[]
	for i in 4400:
		tape.append([i>201,false,1. if i>=604 and i<636 else 0.,i>=900 and i<941,i>=960 and i<1260])
	var reference=[]
	for fps in [30,60,120]:
		var f=race(4,19207,2,4,3)
		var debt=0
		var tick=0
		while tick<tape.size() and not f.closed:
			debt+=60
			while debt>=fps and tick<tape.size() and not f.closed:
				f.step.callv(tape[tick])
				debt-=fps
				tick+=1
		var result=[f.order.duplicate(),tick]
		for r in f.cars: result.append([r.distance,r.x,r.finish_us,r.health,r.fuel])
		if not reference: reference=result
		check(f.closed and result==reference,"same finish with "+str(fps)+" fps input batching")

func fairness_test():
	var restricted=pack()
	var leader=restricted.cars[3]
	leader.opts.limit=35
	leader.base=35.
	leader.speed=35.
	var driver=restricted.brains[3]
	driver.decide(restricted,leader)
	check(driver.gas and not driver.nitro,"rival holds a shared low governor without a second penalty")
	var launches=[]
	for model in Run.Spec.FILES.size():
		var f=race(0,1207,1,4,model)
		var r=f.cars[0]
		r.start=0
		r.x=Run.LANES[0]
		r.distance=0.
		for t in 100:
			r.step(true,false,0.,false,false)
		launches.append(r.speed)
	check(launches.max()-launches.min()<.01,"equal competition acceleration for all models on dry road")
	var f=pack()
	var r=f.cars[0]
	check(r.race_result.key.begins_with("v4/"),"distinct records for the racing line rules")
	for cap in Run.LIMITS:
		var opts=Profile.DEFAULTS.duplicate()
		opts.limit=cap
		var limited=Field.new(opts,4,4,23000,1210,5,2,2,false)
		for t in 960:
			limited.step(true,false,0.,false,t>620)
		check(limited.cars.all(func(car):return car.stats.peak<=minf(cap,270.) and car.fuel>=0),"field honours limit "+str(cap))

func pack_contact_test():
	var f=pack()
	var a=f.cars[0]
	var b=f.cars[1]
	var c=f.cars[2]
	for q in f.cars:
		q.prev_x=q.x
		q.prev_distance=q.distance
	b.distance=a.distance+Run.Spec.LENGTH[a.model]+Run.Spec.LENGTH[b.model]+.15
	c.distance=b.distance+Run.Spec.LENGTH[b.model]+Run.Spec.LENGTH[c.model]+.15
	for q in [a,b,c]:
		q.prev_distance=q.distance
		q.speed=0.
		q.base=0.
	a.distance+=1.25
	a.speed=270.
	a.base=210.
	f.resolve()
	check(a.health<100 and b.health<100 and c.health<100,"chain reaction swept in chronological order")
	check(a.distance<b.distance and b.distance<c.distance and c.speed>0,"no pileup tunnelling")
	f=pack()
	a=f.cars[0]
	b=f.cars[1]
	for q in f.cars:
		q.prev_x=q.x
		q.prev_distance=q.distance
	b.distance=a.distance+Run.Spec.LENGTH[a.model]+Run.Spec.LENGTH[b.model]-.2
	b.prev_distance=b.distance+.6
	b.speed=-8.
	f.resolve()
	check(a.recovery==240 and b.recovery==240,"direct reverse impact disables both cars")
	f=pack()
	a=f.cars[0]
	a.distance=a.finish_m-Run.Spec.LENGTH[a.model]+.01
	a.base=-8.
	a.speed=-8.
	f.step(false,true,0,false,false)
	check(not a.finished and a.nose()<a.finish_m,"reverse crossing grants no finish")

func pass_cue_test():
	var f=pack()
	f.ticks=300
	f.confirmed_rank=4
	f.pending_rank=4
	f.cars[0].distance=650.
	for i in 14: f.standings()
	check(f.rank==1 and not f.cue,"position is live before pass is confirmed")
	f.cars[0].distance=100.
	f.standings()
	check(not f.cue,"transient pass stays quiet")
	f.cars[0].distance=650.
	for i in 16: f.standings()
	check(f.cars[0].events.count("pass")==1 and f.cue.contains("1 / 4"),"one cue for settled overtake")
