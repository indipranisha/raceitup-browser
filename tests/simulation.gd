extends SceneTree
const Run = preload("res://src/run.gd")
const Profile = preload("res://src/profile.gd")
const Vinyl = preload("res://src/vinyl.gd")
const Sound = preload("res://src/sound.gd")
var assertions = 0
var failures = 0
func check(condition,label):
	assertions+=1
	if not condition:
		failures+=1
		printerr("FAIL: ",label)

func test_run():
	var r = Run.new(Profile.DEFAULTS,4,0,false,0,30)
	r.traffic.clear()
	r.start = 0
	return r

func ticks(r,count,go=true,reverse=false,turn=0,brake=false,boost=false):
	for i in count: r.step(go,reverse,turn,brake,boost)

func test_pickups():
	var names=[]
	for route in Run.MAPS.size():
		var r=Run.new(Profile.DEFAULTS,4,route,route==5,0,42)
		var items=r.pickups
		var label=Run.Pickups.NAMES[route]
		check(not names.has(label),"distinct pickup for "+Run.MAPS[route])
		names.append(label)
		check(items.placement(0,route)!=Run.Pickups.new(43).placement(0,route),"random per drive")
		for km in 3:
			var totals=[0,0,0,0]
			for i in range(km*10,km*10+10):
				var p=items.placement(i,route)
				var lane=Run.LANES.find(p.x)
				check(lane>=0 and p.y>=i*100 and p.y<(i+1)*100,"one lane-centred pickup per 100 m")
				if lane>=0: totals[lane]+=1
				check(p==Run.Pickups.new(42).placement(i,route),"reproducible lane and distance")
				if r.tour:
					var point=r.tour.ahead_on_road(p.y-i*100,p.x)
					check(is_equal_approx(point.length(),Run.Tour.R+p.x),"both sides of World Tour ring")
			check(totals==[3,3,2,2],"six regular and four oncoming pickups per km")
		if r.tour:
			r.tour.before=items.nearby[0].at-Vector2.RIGHT
			r.tour.pos=r.tour.before+Vector2.RIGHT*2
			r.speed=90
			items.advance(r)
			items.advance(r)
			check(items.count==1 and r.score()==100,"globe scores once independently of stars")
			continue
		r.traffic.clear()
		r.start=0
		for i in 10:
			var p=items.placement(i,route)
			r.distance=p.y-.4
			r.x=p.x
			r.base=90.
			r.step(true,false,0,false,false)
			check(items.count==i+1 and r.score()==floori(r.distance)+100*(i+1),"moving car collects "+label)
		r.distance=0
		items.refresh(r)
		check(items.nearby.is_empty() and r.result().pickups==10,"backtracking cannot repeat pickups")
		r.distance=990
		r.finish_m=1000
		items.refresh(r)
		check(items.nearby.is_empty(),"no pickups past finish")

func test_scaling():
	var q=preload("res://src/graphics.gd").new()
	var max_tier=2 if OS.has_feature("web") else 3
	q.configure(0,"Apple M3 Max")
	check(q.tier==max_tier and q.ceiling==max_tier,"highest supported quality on graphics adapter")
	for i in 260: q.sample(1.0/30)
	check(q.tier==max_tier-1,"sustained slow frames reduce quality by one tier")
	for i in 200: q.sample(1.0/25)
	check(q.tier==1,"fallback to Low")
	for adapter in ["Apple Software Renderer","softpipe"]:
		q.configure(0,adapter)
		check(q.tier==1 and q.ceiling==1,"conservative software preset")
	q.configure(0,"llvmpipe")
	check(q.tier==1 and q.ceiling==1,"software adapter")
	for i in 220: q.sample(1./25.)
	check(q.economy,"auto fallback under sustained pressure")
	var refreshes=0
	for i in 120:
		if q.mirror_tick(1./60.): refreshes+=1
	check(refreshes==30,"economy mirror pace")
	for i in 1200: q.sample(1./60.)
	check(not q.economy and q.tier==1,"recover without exceeding software ceiling")
	q.configure(0,"Intel Iris")
	check(q.tier==2,"integrated adapter")
	for i in 780: q.sample(1.0/60)
	check(q.tier==max_tier,"recover up to the platform ceiling after sustained headroom")
	for tier in [1,2,3]:
		q.configure(tier,"GPU")
		var count=0
		for frame in 600:
			q.sample(1.0/30)
			if q.mirror_tick(1.0/30): count+=1
		check(q.tier==mini(tier,max_tier) and count>=300,"manual preset with live mirror")
	q.configure(1,"GPU")
	var updates=0
	for i in 100:
		for delta in [.02,.06,.02]:
			if q.mirror_tick(delta): updates+=1
	check(updates==200,"uneven mirror cadence")
	check(not q.mirror_tick(.1,false) and not q.mirror_due,"hidden mirror sleeps")
	check(q.mirror_tick(.001,true),"immediate mirror on re-enable")
	check(q.mirror_tick(2.) and not q.mirror_tick(.001),"no catch-up burst after stall")
	var r=test_run()
	ticks(r,1,true,false,1)
	check(r.speed>0 and r.steer>0,"immediate throttle and steering response")
	ticks(r,100,true,false,0,false,true)
	r.crash()
	ticks(r,240,true,false,0,false,true)
	ticks(r,1,true,false,0,false,true)
	check(r.speed>0 and not r.boost,"held forward after impact, no automatic boost")
	ticks(r,1)
	ticks(r,1,true,false,0,false,true)
	check(r.boost,"fresh boost after respawn")
	for level in 5:
		var road=Run.new(Profile.DEFAULTS,level,2,true,0,34)
		road.start=0
		ticks(road,1800,false)
		check(road.stats.hits==0,"stationary player safe in starting lane")
		var a=road.traffic[0]
		a.d=110.0
		a.turn=285
		a.to=a.lane^1
		var sign1=road.indicator(a)
		a.back=true
		a.turn=135
		check(sign1==-road.indicator(a),"return signals")
	var p=Profile.new("user://not-used-read-only-qa.json")
	for key in ["view","graphics","music","limit","length_m"]:
		var obj=p.data.duplicate(true)
		obj.options[key]=9999
		check(not p.valid(obj),"reject bad option "+key)
	for key in ["tyre","finish","tint","model","horn"]:
		var obj=p.data.duplicate(true)
		obj.cars[0][key]=-1
		check(not p.valid(obj),"reject damaged car "+key)
	var damaged=p.data.duplicate(true)
	damaged.cars[0].vinyl["Left front door"][0].image="bogus"
	check(not p.valid(damaged),"reject damaged art")
	check(p.valid(p.data),"accept default profile")

func test_damage():
	var spec=preload("res://src/vehicle_spec.gd")
	for id in 9:
		for view in 4:
			var r=Run.new(Profile.DEFAULTS,4,0,true,4800,36,id)
			r.start=0
			r.opts.view=view
			r.base=110
			var t=r.traffic[0]
			r.traffic=[t]
			t.x=r.x+spec.WIDTH[id]+spec.WIDTH[t.model]-.12
			t.v=19.
			t.d=.3
			ticks(r,1,true,false,1)
			check(r.health>=93 and r.health<=97 and not r.recovery and r.speed>100 and r.speed<110,"partial brush slows all bodies across views")
			check(r.scrape_tick==r.elapsed and r.scrape_point.x>0 and r.stats.hits==1,"contact origin")
			var once=r.health
			ticks(r,8,true,false,1)
			check(r.health==once and r.stats.hits==1 and r.stats.passes==0,"rubbing does not hit every tick or award a pass")
			t.x=r.x
			t.v=-20.
			t.d=spec.LENGTH[id]+spec.LENGTH[t.model]+.1
			ticks(r,1)
			check(r.health==0 and r.recovery==240 and r.events.count("hit")==1,"head-on after scrape")
			check(r.scrape_tick==r.elapsed,"fresh impact sparks during repair")
			ticks(r,119)
			check(r.health==0 and r.recovery==121,"zero throughout repair")
			ticks(r,1)
			check(r.health==100 and r.recovery==120,"repaired on respawn")
			ticks(r,120)
			t.d=0
			t.x=r.x-1.72
			ticks(r,1)
			check(r.health==100 and r.shield==299 and abs(t.d)>150,"protected car cannot lose health")
	var r=test_run()
	var car={}
	for tick in 5*Run.RUB_TICKS:
		r.elapsed+=1
		r.damage(5,car,"scrape")
	check(r.health==75 and not r.recovery and r.stats.hits==1,"sustained contact gets timed wear")
	r.health=3
	r.elapsed+=1
	r.damage(5,car,"scrape")
	check(r.health==0 and r.recovery==240 and r.damage_amount==3,"final scratch triggers a single recovery")
	var road=test_run()
	road.x=7.25
	road.base=54
	ticks(road,1,true,false,1)
	check(road.health==95 and not road.recovery,"rail brush")
	check(road.scrape_tick==road.elapsed and road.scrape_point.x>0 and road.speed<54.,"right rail sparks and friction")
	for side in [-1,1]:
		var wall=test_run()
		wall.x=side*7.25
		wall.base=210.
		ticks(wall,1,true,false,side)
		check(is_equal_approx(wall.speed,210.*.985) and wall.scrape_point.x*side>0,"first brush friction and side")
		wall.brush_edge(side)
		check(is_equal_approx(wall.speed,210.*.985),"no double drag on simultaneous contacts")
		ticks(wall,35,true,false,side)
		check(is_equal_approx(wall.speed,195.3) and wall.health==90 and wall.stats.hits==1,"sustained friction is bounded and wear still timed")
		ticks(wall,40,true,false,-side)
		check(is_equal_approx(wall.speed,210.) and wall.elapsed-wall.scrape_tick>wall.SPARK_TICKS,"leave wall and regain speed")
		var loop=Run.new(Profile.DEFAULTS,4,5,true,0,20,8)
		loop.start=0
		loop.base=120.
		var track=loop.tour
		track.vehicles.clear()
		track.pos=track.radial(.15)*(track.R+7.749 if side==1 else track.INNER-7.899)
		track.yaw=.15-side*.35
		ticks(loop,1,true,false,side)
		check(loop.health==95 and loop.speed<120 and loop.scrape_point.x*side>0,"World Tour edge friction and direction")
	var fast=test_run()
	fast.x=7.25
	fast.base=210.
	fast.boost_ramp=1.
	ticks(fast,35,true,false,1,false,true)
	check(fast.boost and is_equal_approx(fast.speed,251.1),"friction preserves active boost")
	var slow=test_run()
	slow.x=-7.25
	slow.base=-8.
	ticks(slow,1,false,true,1)
	check(slow.scrape_point.x<0 and slow.speed<0 and slow.speed> -8 and slow.health==100,"slow reverse scrape without damage")
	var safe=test_run()
	safe.x=7.25
	safe.base=210.
	safe.shield=60
	ticks(safe,35,true,false,1)
	check(safe.scrape_tick<0 and safe.speed==210. and safe.health==100,"shield blocks scrape effects")
	var idle=Run.new(Profile.DEFAULTS,4,5,true,0,20,8)
	idle.start=0
	var tour=idle.tour
	var behind=tour.vehicles[0]
	tour.vehicles=[behind]
	tour.pos=tour.radial(tour.yaw)*(tour.R-1.75)
	behind.orbit=tour.yaw-.034
	behind.pos=tour.radial(behind.orbit)*(tour.R-1.75)
	behind.v=25.
	ticks(idle,240,false)
	check(idle.health==100 and behind.pos.distance_to(tour.pos)>4.55,"World Tour traffic queues behind a stopped car")
	for frontal in [false,true]:
		var trip=Run.new(Profile.DEFAULTS,4,5,true,0,20,8)
		var a=trip.tour
		var t=a.vehicles[0]
		a.vehicles=[t]
		trip.start=0
		trip.base=85
		t.v=-12.0 if frontal else 14.0
		t.orbit=a.yaw+(.0108 if frontal else .001)
		t.pos=a.radial(t.orbit)*(a.R+(1.75 if frontal else -1.75))
		a.pos=a.radial(a.yaw)*(a.R+(1.75 if frontal else -3.50))
		ticks(trip,1)
		if frontal:
			check(trip.health==0 and trip.recovery==240,"World Tour frontal")
		else:
			check(trip.health==97 and trip.scrape_point.x>0 and not trip.recovery,"World Tour scrape")
			check(trip.tour.pos.distance_to(t.pos)>1.88,"World Tour scrape separation")

func test_contacts():
	var spec=preload("res://src/vehicle_spec.gd")
	for camera in 4:
		for player in 5:
			for other in 5:
				for approach in [0,1,2,3]:
					var r=Run.new(Profile.DEFAULTS,4,player,true,7000,78,player)
					r.opts.view=camera
					r.start=0
					var t=r.traffic[0]
					r.traffic=[t]
					t.model=other
					t.x=r.x
					t.d=-8.0 if approach==2 else 12.0
					t.v=[-17.0,9.0,0.0,-17.0][approach]
					r.base=[75,75,-8,210][approach]
					if approach==3: r.boost_ramp=1.0
					for i in 140:
						r.step(approach!=2,approach==2,0,false,true)
						if r.stats.hits: break
					var label="contact %d/%d/%d/%d"%[camera,player,other,approach]
					if approach in [0,3]:
						check(r.recovery==240 and r.stats.hits==1 and r.speed==0 and r.health==0,label)
					else:
						check(not r.recovery and r.stats.hits==1 and r.health>0 and r.health<100,label)
					check(absf(t.d)>0.88*(spec.LENGTH[player]+spec.LENGTH[other]),"no penetration at contact")
					ticks(r,1)
					check(r.stats.hits==1,"single impact")
		var r=Run.new(Profile.DEFAULTS,4,0,true,0,39,2)
		r.start=0
		r.opts.view=camera
		var t=r.traffic[0]
		t.x=r.x
		t.model=4
		t.d=4.91
		t.v=-17.0
		ticks(r,1)
		check(r.recovery==240 and t.d>4.05,"long bodies register before old threshold")
		ticks(r,240)
		t.d=4.58
		t.x=r.x
		t.v=-17
		ticks(r,1)
		check(absf(t.d)>152 and r.stats.hits==1,"no shield overlap")
		r.shield=0
		t.d=0
		t.x=r.x+2.02
		t.v=0
		r.base=40
		r.steer=1
		ticks(r,1,true,false,1)
		check(not r.recovery and r.health in range(93,98) and r.speed>0 and r.scrape_tick==r.elapsed,"side swipe during turn")
	var axis=Vector2(0,1)
	check(spec.sweep(Vector2(0,15),Vector2(0,-15),axis,axis,2,4)>0,"swept impact between ticks")
	check(spec.sweep(Vector2(3,15),Vector2(3,-15),axis,axis,2,4)<0,"passing in adjacent lane")
	for clock in [0,5399,17999,23399,35999]:
		var r=Run.new(Profile.DEFAULTS,0,1,true,clock,72,3)
		r.start=0
		ticks(r,60,false)
		check(r.world==(clock+60)%36000,"clock phase boundary")

func test_free_roam():
	var r=Run.new(Profile.DEFAULTS,4,0,true,0,123)
	var numbers=[]
	for t in r.traffic:
		check(t.number>=100000 and t.number<=999999 and not numbers.has(t.number),"unique six-digit plate")
		numbers.append(t.number)
		check(t.city in Run.CITIES,"traffic city")
	r.recycle(r.traffic[0])
	check(not numbers.has(r.traffic[0].number),"replacement gets a new plate")
	r.traffic.clear()
	r.start=0
	r.path=23.75
	r.stats.passes=2
	check(r.score()==123 and r.result().score==123,"distance and near-miss points")
	ticks(r,90,false,true)
	check(r.score()==123,"reversing earns no points")
	check(test_run().result().has_all(["time","score","pickups"]),"race stores both time and points")

func test_laps():
	var r=test_run()
	ticks(r,20000,false)
	check(r.elapsed==20000 and not r.finished and not r.distance,"clock alone never finishes")
	r.distance=1999.0
	r.path=1999.0
	ticks(r,120,false,true)
	var backed=r.distance
	ticks(r,25)
	check(backed<1996 and not r.finished and r.progress_m()==r.distance,"reverse loses position")
	ticks(r,120)
	check(r.finished and r.distance==2000 and r.path>2000 and r.result().metres==2000,"exact line with reverse")
	var time=r.elapsed
	ticks(r,60)
	check(r.elapsed==time and r.events.count("finish")==1,"finish is final")
	var slow=test_run()
	slow.opts.limit=35
	var fast=test_run()
	ticks(slow,15000)
	ticks(fast,15000)
	check(slow.finished and fast.finished and fast.elapsed<slow.elapsed,"faster lap saves time")
	for length in Run.LENGTHS:
		var opts=Profile.DEFAULTS.duplicate()
		opts.length_m=length
		var race=Run.new(opts,0,0,false,0,13)
		race.traffic.clear()
		race.start=0
		race.distance=length-.01
		ticks(race,5)
		check(race.finished and race.distance==length,"selected race length")
	var file="user://legacy-lap-%d.json"%Time.get_ticks_usec()
	var p=Profile.new(file)
	p.data.options.erase("length_m")
	p.data.options.duration=240
	p.data.stamps=[2]
	p.data.records={"Sunny Coast · L5 · 240s · Manual":{"last":{"time":11220}}}
	p.save()
	p=Profile.new(file)
	check(p.data.options.length_m==2000 and not p.data.options.has("duration") and p.data.stamps==[2],"legacy race options")
	p.record(slow)
	p.record(fast)
	check(p.data.records.size()==3 and p.data.records.has("Sunny Coast · L5 · 240s · Manual"),"old records and cap groups separate")
	var old_time=fast.elapsed
	fast.elapsed+=300
	p.record(fast)
	check(p.data.records[p.recent_key].time.value==old_time,"best lap retained")
	for suffix in ["",".bak"]: DirAccess.remove_absolute(file+suffix)

func test_nitrox_assist():
	var r=Run.new(Profile.DEFAULTS,0,0,false,0,30)
	r.start=0
	var lead=r.traffic[1]
	lead.x=r.x
	lead.d=12.
	lead.v=4.
	r.traffic=[lead]
	ticks(r,1,true,false,0,false,true)
	check(not r.boost and r.fuel==6000,"traffic suppresses Nitrox")
	r.traffic.clear()
	ticks(r,1,true,false,0,false,true)
	check(r.boost and r.fuel<6000,"held Nitrox resumes on a clear road")
	ticks(r,1,true,false,0,true,true)
	ticks(r,1,true,false,0,false,true)
	check(not r.boost,"manual braking still needs a fresh boost press")

func test_ramp():
	for level in 5:
		for route in Run.COURSES:
			var car=Run.new(Profile.DEFAULTS,level,route,false,0,30)
			car.start=0
			car.traffic.clear()
			ticks(car,420)
			var cap=[90,120,150,180,210][level]
			check(is_equal_approx(car.speed,cap),"route %d tier %d"%[route,level])
			ticks(car,90,true,false,0,false,true)
			check(is_equal_approx(car.speed,[150,180,210,240,270][level]),"route %d tier %d boost"%[route,level])
			check(car.speed<=Run.FULL_SPEED and car.rpm<8000,"instruments in range")
	var road=test_run()
	var lead={"d":145.0,"v":20.0}
	check(road.open_lane(lead),"clear at low speed")
	road.base=210
	check(not road.open_lane(lead),"reserve space for a 270 km/h approach")
	var limited=test_run()
	limited.opts.limit=120
	ticks(limited,260,true,false,0,false,true)
	check(limited.speed==120,"user limit enforced even with boost")
	var r=test_run()
	ticks(r,420)
	for tick in 90:
		var old=r.speed
		ticks(r,1,true,false,0,false,true)
		check(r.speed>=old and r.speed-old<1.1,"nitrox smooth rise")
		if tick==44: check(is_equal_approx(r.speed,240.0),"halfway to peak")
	check(is_equal_approx(r.speed,270.0),"full boost at 1.5 seconds")
	for tick in 72:
		var old=r.speed
		ticks(r,1)
		check(not r.boost and r.speed<=old and old-r.speed<1.37,"nitrox smooth coast")
	check(is_equal_approx(r.speed,210.0),"base restored")
	r.fuel=1800
	ticks(r,90,true,false,0,false,true)
	ticks(r,1,true,false,0,false,true)
	check(not r.boost and r.speed>269 and r.locked,"smooth empty tank")
	r.crash()
	check(r.boost_power==0,"no stored boost after impact")
	ticks(r,240)
	var hidden_ticks=0
	for tick in 300:
		if r.shield_blink_off(): hidden_ticks+=1
		ticks(r,1)
	check(hidden_ticks==60 and not r.shield_blink_off() and r.protection_strength()==0,"100 ms blink twice per second for five seconds")
	r.opts.reduced=true
	r.shield=99
	var steady=r.protection_strength()
	ticks(r,17)
	check(steady==r.protection_strength(),"steady shield with reduced motion")

class MusicProbe extends Sound:
	var hits={}
	var valid=true
	func play(kind,pitch,db,music=false):
		hits[kind]=hits.get(kind,0)+1
		valid=valid and music and is_finite(pitch) and pitch>0 and is_finite(db) and db<=0

func test_music():
	var probe=MusicProbe.new()
	check(probe.SONGS.size()==20,"full music library")
	for i in probe.SONGS.size():
		probe.hits.clear()
		var tempo=probe.SONGS[i][1]
		check(tempo>=136 and tempo<=156,"upbeat tempo")
		for beat in 256: probe.note(i,beat,1.0)
		check(probe.valid and probe.hits.get("kick",0)>=96 and probe.hits.get("bass",0)>=96,"rhythm section")
		check(probe.hits.has("lead"+str(int(i/4.0))) and probe.hits.has("clap") and probe.hits.has("chop"),"lead and lift")
		for kind in probe.hits:
			var clip=probe.sample(kind)
			check(clip.get_length()>0 and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED,"one-shot instrument")
	probe.free()

func test_lane_control():
	for level in 5:
		var r=Run.new(Profile.DEFAULTS,level,0,true,0,9)
		r.start=0
		r.traffic.clear()
		ticks(r,120)
		for side in [1,-1]:
			var start=r.x
			ticks(r,15,true,false,side)
			var chosen=r.x
			check((chosen-start)*side>.7,"steering input L%d"%level)
			ticks(r,180)
			check(is_equal_approx(r.x,chosen),"no auto centring L%d"%level)
		r.opts.assist=true
		for lane in Run.LANES:
			r.x=lane+.64
			ticks(r,90)
			check(is_equal_approx(r.x,lane),"optional centring L%d"%level)
		var tour=Run.new(Profile.DEFAULTS,level,5,true,0,9)
		tour.start=0
		tour.tour.vehicles.clear()
		check(absf(tour.tour.pos.length()-(Run.Tour.R-5.25))<.001,"tour starts inside the lane")
		ticks(tour,120)
		ticks(tour,8,true,false,1)
		var chosen_radius=tour.tour.pos.length()
		ticks(tour,120)
		check(absf(tour.tour.pos.length()-chosen_radius)<.012,"world tour holds lateral offset L%d"%level)

func test_players():
	var path="user://drivers-%d.json"%Time.get_ticks_usec()
	var profile=Profile.new(path)
	var old=profile.data
	for key in ["player","others","unlocked"]: old.erase(key)
	old.cars.resize(5)
	old.stamps=range(10)
	old.records={"legacy":{"time":{"value":4800,"car":"Hatchback","hits":0,"metres":2000,"date":"test"}}}
	profile.save()
	profile=Profile.new(path)
	check(not profile.warning and profile.data.cars.size()==9 and profile.open_level()==2,"legacy unlocks and garage")
	check(not profile.switch_player("   ") and not profile.switch_player("a".repeat(19)),"invalid names")
	check(profile.switch_player(" Alex ") and profile.data.records.has("legacy"),"first driver inherits")
	check(profile.switch_player("Sam") and not profile.data.records and profile.open_level()==0,"second driver starts fresh")
	var race=Run.new(Profile.DEFAULTS,0,6,false,0,72,6)
	race.traffic.clear()
	ticks(race,10000)
	profile.record(race)
	profile=Profile.new(path)
	check(profile.players()==["Alex","Sam"] and profile.data.player=="Sam","saved names and selection")
	check(profile.data.stamps==[25] and profile.data.records.values()[0].time.car=="Formula 1","new driver owns race")
	check(profile.switch_player("alex") and profile.data.player=="Alex" and profile.open_level()==2,"case insensitive lookup")
	check(profile.scores("Sam").size()==1 and not profile.scores("Sam").has("legacy"),"offline ranks isolated")
	# Recreate a multi-player 0.8.3 save with different progress for each driver.
	profile.data.erase("course_count")
	profile.data.stamps=range(15)+[27]
	profile.data.others.Sam.stamps=range(5)+[25]
	profile.save()
	profile=Profile.new(path)
	check(profile.open_level()==3 and profile.count(2)==6,"preserve previously unlocked tier across an older migration")
	check(profile.switch_player("Sam") and profile.open_level()==1 and profile.count(0)==6,"other drivers keep six-course unlocks")
	check(profile.switch_player("Alex") and Profile.new(path).open_level()==3,"retain unlocks across reload")
	profile.read_only=true
	check(not profile.switch_player("Sam") and profile.data.player=="Alex" and profile.data.records.has("legacy"),"rollback failed switch")
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)

func test_transmission():
	for tier in Run.CAPS.size():
		for limit in Run.LIMITS:
			var drive=Run.new(Profile.DEFAULTS,tier,0,true,0,30)
			drive.opts.limit=limit
			drive.traffic.clear()
			drive.start=0
			var cap=minf(limit,Run.CAPS[tier])
			var label="tier %d limit %d"%[tier,limit]
			ticks(drive,600)
			check(drive.speed==cap and drive.gear==6 and drive.rpm<4000,"settled in sixth "+label)
			check(drive.events.count("upshift")==5,"five upshifts "+label)
			var settled=drive.rpm
			ticks(drive,120,true,false,0,false,true)
			check(drive.speed==minf(limit,cap+Run.BOOST_KMH) and drive.gear==6,"boost speed "+label)
			if limit>cap: check(drive.rpm>settled and drive.rpm<6500,"boost RPM "+label)
			ticks(drive,120)
			check(absf(drive.rpm-settled)<1 and not drive.events.has("downshift"),"stable boost release "+label)
	var r=test_run()
	check(r.gear_label()=="N","neutral before start")
	var gears=[]
	for tick in 480:
		ticks(r,1)
		if r.gear not in gears: gears.append(r.gear)
		check(r.rpm>=850 and r.rpm<8000,"rpm range")
	check(gears==[1,2,3,4,5,6] and r.events.count("engage")==1 and r.events.count("upshift")==5,"all six gears")
	ticks(r,210,true,false,0,true)
	check(r.events.count("hard_stop")==1 and r.events.count("downshift")==5 and r.gear_label()=="N","one hard brake through downshifts")
	ticks(r,20,false,true)
	check(r.gear_label()=="R","reverse indicator")
	ticks(r,20,false,false,0,true)
	check(r.events.count("stop")==1,"gentle stop cue")
	r=test_run()
	ticks(r,90)
	ticks(r,35,true,false,1)
	ticks(r,60)
	check(r.events.count("lane")==1,"one lane crossing")
	r.crash()
	check(r.gear_label()=="N" and r.rpm==850. and not r.shift_ticks,"impact resets driveline")
	for kind in Sound.DRIVING:
		var clip=load(Sound.DRIVING[kind])
		check(clip.format==AudioStreamWAV.FORMAT_16_BITS and clip.get_length()>.15,kind+" native PCM")
		if kind in Sound.BEDS:
			check(clip.loop_mode==AudioStreamWAV.LOOP_FORWARD and clip.loop_begin==0 and clip.loop_end>=18*clip.mix_rate,kind+" full length loop")
		else:
			check(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED,kind+" one shot")

func test_approaches():
	# Test both traffic orders. Sustained side contact previously masked
	# the frontal impact when the rubbing car was first in the array.
	for route in Run.COURSES:
		for id in Run.Spec.FILES.size():
			for swap in [false,true]:
				var r=Run.new(Profile.DEFAULTS,4,route,true,22000,16,id)
				r.start=0
				r.base=210.
				r.boost_ramp=1.
				var side=r.traffic[0]
				var nose=r.traffic[1]
				side.x=r.x+Run.Spec.WIDTH[id]+Run.Spec.WIDTH[side.model]-.07
				side.d=0.
				side.v=16.
				nose.x=r.x
				nose.d=Run.Spec.LENGTH[id]+Run.Spec.LENGTH[nose.model]+.45
				nose.v=-24.
				r.traffic=[nose,side] if swap else [side,nose]
				ticks(r,1,true,false,0,false,true)
				check(r.health==0 and r.recovery==240 and r.stats.hits==1,"boosted contact %d %d %s"%[route,id,swap])
	var road=test_run()
	road.base=210
	check(not road.open_lane({"d":146.,"v":30.,"velocity":5.}),"slowing lead reserves extra space")
	var rival={"d":52.,"v":17.,"lane":0,"to":1,"x":-1.75,"turn":151,"back":true,"pass":false,"gap":100.}
	road.traffic=[rival]
	ticks(road,1,true,false,0,false,true)
	check(rival.turn==0 and rival.lane==1 and rival.x==-1.75,"cancel dangerous return swing")
	# Rival would reach the player later in the tick, after the finish.
	var finish=test_run()
	finish.distance=finish.finish_m-.01
	finish.base=210.
	finish.traffic=[{"d":4.22,"v":-28.,"x":finish.x,"lane":2,"turn":0,"pass":false,"gap":100.}]
	ticks(finish,1)
	check(finish.finished and finish.health==100,"approach ends at finish line")

func test_handling():
	for id in Run.Spec.FILES.size():
		var r=Run.new(Profile.DEFAULTS,4,0,true,0,21,id)
		r.start=0
		r.traffic.clear()
		var c=r.chassis
		ticks(r,18)
		check(c.wheels[1].load>c.wheels[0].load and c.pitch>0.,"acceleration loads rear %d"%id)
		r.base=85.
		ticks(r,12,true,false,1)
		check(c.wheels[2].angle>c.wheels[0].angle and c.wheels[0].angle>0.,"inside wheel turns tighter %d"%id)
		check(c.wheels[0].load>c.wheels[2].load and c.roll>0.,"outside load %d"%id)
		check(c.understeer>0 and absf(c.slip)>.05,"front grip limit %d"%id)
		ticks(r,12,false,false,1,true)
		check(c.wheels[0].load>c.wheels[1].load and c.oversteer>0 and c.pitch<0.,"braking shifts weight forward %d"%id)
		ticks(r,420)
		check(r.speed==210. and absf(c.slip)<.01,"settles after corner %d"%id)
		ticks(r,90,true,false,0,false,true)
		check(is_equal_approx(r.speed,270.),"all cars can reach boost cap %d"%id)
	var dry=test_run()
	var wet=test_run()
	for r in [dry,wet]:
		r.route=3
		r.distance=104. if r==wet else 28.
		r.base=60.
		ticks(r,30,false,false,0,true)
	check(wet.chassis.wet>.9 and wet.speed>dry.speed+6.,"wet approach extends braking")
	var start=test_run()
	start.route=2
	start.distance=100.
	ticks(start,20)
	check(start.chassis.spin>.05 and start.speed<10.,"wheelspin and traction-limited launch")
	var up=test_run()
	var down=test_run()
	down.distance=48.*PI
	for r in [up,down]:
		r.route=4
		ticks(r,30)
	check(down.base>up.base+1.5,"slope affects acceleration")
	var road=test_run()
	var c=road.chassis
	road.x=-7.23
	for route in [0,1,3]:
		road.route=route
		c.sample(road)
		check(c.wheels[0].surface==[c.SAND,c.GRASS,0,c.GRAVEL][route] and c.wheels[2].surface==c.ASPHALT and c.grip<1.,"split surface %d"%route)
		check(c.wheels[0].bump>.02 and c.wheels[2].bump==0.,"kerb on outside only")
	road.x=-5.25
	road.distance=62.+c.wheels[2].z
	c.sample(road)
	c.suspend(0.,0.)
	check(c.wheels[2].compression<0 and c.wheels[0].compression==0 and c.wheels[3].compression==0,"individual pothole travel")
	road.distance=146.+c.wheels[0].z
	c.sample(road)
	check(c.wheels[0].bump>.02 and c.wheels[1].bump==0.,"front axle reaches bump first")
	check(c.curvature*c.camber<0.,"bank assists bend")
	road.distance=0.
	c.sample(road)
	for tick in 80: c.suspend(0.,0.)
	check(absf(c.wheels[2].compression)<.0001,"damped rebound")
	var engine=test_run()
	engine.rpm=3700.
	engine.gear=1
	var launch=engine.chassis.drive(engine,210.,false,false)
	engine.gear=6
	var top=engine.chassis.drive(engine,210.,false,false)
	engine.rpm=6200.
	check(launch>top and top>engine.chassis.drive(engine,210.,false,false),"gear and RPM affect torque")

func test_impulses():
	var outcomes=[]
	for id in [6,2]:
		var r=Run.new(Profile.DEFAULTS,4,0,true,0,30,id)
		var t=r.traffic[0]
		t.model=1
		t.v=10.
		r.base=72.
		r.speed=72.
		r.touch_car(t,Vector2(.34,4.),Vector2.DOWN,Vector2.DOWN,Vector2.RIGHT)
		check(t.surge>0 and t.push>0 and r.chassis.kick<0,"opposing impulses at glancing impact")
		check(absf(r.chassis.yaw_speed)>0 and r.chassis.dents[2].w>0,"offset front damage and rotation")
		outcomes.append(Vector2(r.speed,t.surge))
		for i in 300:
			r.settle(t)
			r.chassis.steer(r,0.)
		check(not t.has("drift") and absf(r.chassis.yaw)<.001,"traffic and player stabilise")
		r.recycle(t)
		check(not t.has("surge") and not t.has("twist"),"no recycled impulse")
	check(outcomes[1].x>outcomes[0].x and outcomes[1].y>outcomes[0].y,"truck transfers more momentum than Formula")
	var wall=test_run()
	wall.x=7.25
	wall.base=90.
	wall.steer=1.
	ticks(wall,1,true,false,1)
	check(wall.chassis.kick<0 and wall.x<7.25 and wall.chassis.dents[1].w>0,"barrier rebounds inwards")
	wall.crash()
	ticks(wall,120)
	check(wall.chassis.dents[1]==Vector4.ZERO and wall.chassis.kick==0. and wall.chassis.yaw==0.,"repair clears deformation and recoil")

func test_089():
	var r=test_run()
	var t={"d":110.,"v":22.,"model":2,"lane":1,"to":0,"x":-1.75,"turn":275,"back":false}
	r.traffic=[t]
	check(r.approaching_lane(t),"signalled destination reserved for braking")
	t.turn=0
	check(not r.approaching_lane(t),"adjacent traffic does not slow the player")
	r.route=4
	check(not r.open_lane(t),"no weave beyond blind crest")
	r.route=0
	check(r.open_lane(t),"same move allowed with clear visibility")
	r.shield=1
	check(not r.open_lane(t),"no new weave during protection")
	for id in Run.Spec.FILES.size():
		for view in Run.VIEWS.size():
			r=Run.new(Profile.DEFAULTS,4,2,true,0,20,id)
			r.start=0
			r.opts.view=view
			r.shield=1
			r.base=210.
			r.boost_ramp=1.
			t=r.traffic[0]
			t.x=r.x
			t.d=45.
			t.v=-22.
			var adjacent=r.traffic[1]
			adjacent.d=45.
			r.traffic=[t,adjacent]
			ticks(r,1,true,false,0,false,true)
			check(r.speed==270. and r.shield==0 and absf(t.d)>150. and adjacent.d<46.,"shield exit clears only hazards %d/%d"%[id,view])
			ticks(r,45,true,false,0,false,true)
			check(r.health==100 and r.stats.hits==0,"escape time at full boost")
			r.traffic=[t]
			t.d=Run.Spec.LENGTH[id]+Run.Spec.LENGTH[t.model]+.4
			t.x=r.x
			t.v=-25.
			ticks(r,1,true,false,0,false,true)
			check(r.health==0 and r.recovery==240,"unprotected boosted impact %d/%d"%[id,view])
	var trip=Run.new(Profile.DEFAULTS,4,5,true,0,9)
	trip.start=0
	trip.base=210.
	trip.boost_ramp=1.
	trip.shield=1
	var tour=trip.tour
	t=tour.vehicles[0]
	t.orbit=tour.yaw+.08
	t.pos=tour.radial(t.orbit)*(tour.R+1.75)
	tour.pos=tour.radial(tour.yaw)*(tour.R+1.75)
	ticks(trip,1,true,false,0,false,true)
	check(t.pos.distance_to(tour.pos)>150. and trip.health==100,"World Tour protected lane exit")
	r=test_run()
	r.base=36.
	r.speed=36.
	t={"model":1,"v":17.}
	r.touch_car(t,Vector2(0.,4.),Vector2.DOWN,Vector2.DOWN,Vector2.RIGHT)
	check(r.health==100 and r.stats.hits==0 and r.speed==36.,"no impact when pulling apart")
	var damage=[]
	for id in [6,2]:
		r=Run.new(Profile.DEFAULTS,4,0,true,0,9,id)
		r.speed=90.
		r.base=r.speed
		r.touch_car({"model":1,"v":8.},Vector2(0.,4.),Vector2.DOWN,Vector2.DOWN,Vector2.RIGHT)
		damage.append(100-r.health)
	check(damage[0]>damage[1] and damage[1]>=8,"mass affects non-fatal bumper damage")

func test_094():
	var r=test_run()
	# Check every sampling alignment at 15, 30 and 60 fps.
	for stride in [4,2,1]:
		for phase in stride:
			var blinks=0
			var last=false
			for step in range(phase,Run.SHIELD_TICKS,stride):
				r.shield=Run.SHIELD_TICKS-step
				var hidden=r.shield_blink_off()
				if hidden and not last: blinks+=1
				last=hidden
			check(blinks==10 and not last,"whole car blink cadence at "+str(Run.HZ/stride)+" fps")
	r.opts.reduced=true
	r.shield=300
	var steady=r.protection_strength()
	r.shield=285
	check(steady>0. and r.protection_strength()==steady and not r.shield_blink_off(),"steady reduced body")
	r.shield=0
	check(r.protection_strength()==0. and not r.shield_blink_off(),"blink ends on expiry")
	r=test_run()
	var mover={"model":1,"lane":0,"to":1,"x":-1.75,"turn":91,"back":true,"v":20.,"gap":100.,"pass":false,"d":145.}
	var blocker=mover.duplicate()
	blocker.turn=0
	blocker.x=-5.25
	blocker.d=176.
	r.traffic=[mover,blocker]
	ticks(r,1)
	check(mover.turn==0 and mover.lane==1 and mover.x==-1.75,"cancel return if gap closes during second signal")
	r.speed=270.
	r.base=210.
	mover.d=250.
	blocker.d=302.
	check(not r.open_lane(mover),"full-speed stagger includes a lane change")
	blocker.d=355.
	check(r.open_lane(mover),"no blanket ban on safe lane changes")
	# A squeeze cannot push the player through the other rival.
	r=Run.new(Profile.DEFAULTS,4,0,true,0,88)
	r.speed=121.
	r.x=-3.5
	r.prev_x=r.x
	var left=r.traffic[0]
	var right=r.traffic[1]
	r.traffic=[left,right]
	for car in r.traffic:
		car.d=0.
		car.old_d=0.
		car.v=12.
		car.x=r.x+(-1.75 if car==left else 1.96)
		car.old_x=car.x
	r.resolve_contacts(.56)
	check(r.x< -3.42 and left.x< -5.25 and r.health>0 and r.health<100,"squeeze shares separation")
	# Ring traffic must brake through the angle wrap, in either direction.
	for sign_dir in [-1.,1.]:
		r=Run.new(Profile.DEFAULTS,4,5,true,0,20)
		var tour=r.tour
		var follower=tour.vehicles[0]
		var leader=tour.vehicles[1]
		tour.vehicles=[leader,follower]
		for car in tour.vehicles:
			car.v=sign_dir*20.
			car.orbit=sign_dir*(PI+(.012 if car==leader else -.012))
			car.pos=tour.radial(car.orbit)*(tour.R-1.75*sign_dir)
		tour.resolve_traffic(r,0.)
		check(absf(follower.velocity)<3. and absf(leader.velocity)==20.,"ring queue across seam")
	for swap in [false,true]:
		r=Run.new(Profile.DEFAULTS,4,5,true,0,20,6)
		var tour=r.tour
		r.speed=270.
		r.base=210.
		tour.yaw=0.
		tour.before=Vector2(tour.R+1.75,0.)
		tour.pos=tour.before+Vector2(0.,-1.25)
		var nose=tour.vehicles[0]
		var side=tour.vehicles[1]
		nose.v=-24.
		nose.orbit=6./tour.R
		nose.pos=tour.radial(nose.orbit)*(tour.R+1.75)
		side.v=15.
		side.orbit=0.
		side.pos=tour.before-Vector2(1.87,0.)
		tour.vehicles=[nose,side] if swap else [side,nose]
		tour.resolve_traffic(r,1.25)
		check(r.health==0 and r.stats.hits==1 and r.stats.passes==0 and tour.pos.y> -1.25,"tour frontal priority and impact clamp")

func _initialize():
	test_094()
	test_089()
	test_handling()
	test_impulses()
	test_approaches()
	test_transmission()
	test_lane_control()
	test_players()
	test_music()
	test_laps()
	test_nitrox_assist()
	test_ramp()
	test_free_roam()
	test_contacts()
	test_damage()
	test_pickups()
	test_scaling()
	var r = test_run()
	ticks(r,150)
	check(r.speed>=76. and r.speed<=86.,"torque curve keeps launch near 80 km/h in 2.5 s")
	# Test at a fixed baseline of 50 with no accumulated boost multiplier.
	r.base = 50.0
	ticks(r,1,true,false,0,false,true)
	check(r.speed>r.base and r.speed-r.base<.05,"no instant boost jump")
	ticks(r,119,true,false,0,false,true)
	check(r.fuel==3600,"60% after two seconds")
	ticks(r,180,true,false,0,false,true)
	check(r.fuel==0 and is_equal_approx(r.speed,270.0),"boost cap and depletion")
	ticks(r,600,true,false,0,false,true)
	check(not r.boost and r.fuel==3000 and r.speed==210.0,"lockout + 50% recharge")
	ticks(r,600)
	check(r.fuel==6000,"20 second refill")
	ticks(r,60,true,false,1,true,true)
	check(not r.boost and r.x> -5.25,"brake overrides boost, steer")
	ticks(r,200,false,true)
	check(r.speed==-8,"one hold to reverse")
	ticks(r,60,false)
	check(r.speed==0,"reverse release")
	r = test_run()
	check(r.finish_m==2000,"default 2 km")
	for i in 2:
		ticks(r,780)
		var clock = r.world
		var pos = r.distance
		r.x = 5
		r.crash()
		ticks(r,119)
		check(r.x==5 and r.recovery==121,"repair in place")
		ticks(r,1)
		check(r.x<0 and r.recovery==120,"respawn at 2s")
		ticks(r,120)
		check(r.distance==pos and r.world==clock and r.shield==300,"4s no movement")
		ticks(r,299)
		r.crash()
		check(r.shield==1 and not r.recovery,"last shield tick")
		ticks(r,1)
		check(not r.shield,"shield expires")
	ticks(r,4200)
	check(r.finished and r.elapsed==r.active+480 and r.distance==2000,"two repairs counted in finish time")
	check(r.stats.split>0,"500m split")
	r = test_run()
	r.distance=r.finish_m-.2
	r.traffic.append({"d":4.02,"v":-12.0,"x":-5.25,"lane":2,"turn":0,"pass":false,"gap":100})
	r.base=105
	ticks(r,1)
	check(not r.finished and r.recovery and r.distance<r.finish_m,"impact before finish")
	ticks(r,240)
	r.traffic.clear()
	ticks(r,30)
	check(r.finished and r.result().metres==r.finish_m,"respawn then cross")
	for gap in [0.5,1.0,-0.4]:
		r = test_run()
		r.traffic.append({"d":6.0,"v":-12.0,"x":r.x+1.86+gap,"lane":1,"turn":0,"pass":false,"gap":100})
		ticks(r,50)
		check(r.stats.passes==int(gap==0.5) and r.stats.hits==int(gap<0),"pass at "+str(gap))
	var file = "user://simulation-%d.json"%Time.get_ticks_usec()
	var p = Profile.new(file)
	for level in 5:
		for route in Run.COURSES:
			r = Run.new(p.data.options,level,route,false,0,7)
			r.traffic.clear()
			ticks(r,10000)
			check(r.finished and r.distance==2000 and r.result().metres==2000,"2 km map")
			p.record(r)
			p.record(r)
			check(p.open_level()==mini(4,level+int(route==Run.COURSES.back())),"unlock distinct clears")
	check(p.data.records.size()==35 and p.data.stamps.size()==35,"35 records and stamps")
	p=Profile.new(file)
	check(p.open_level()==4 and p.count(4)==7,"reloaded stamps")
	check(p.data.records.size()==35,"reloaded records")
	check(p.data.stamps.has(34) and not p.data.stamps.has(35),"last Car World stamp")
	var invalid=p.data.duplicate(true)
	invalid.stamps.append(35)
	check(not p.valid(invalid),"reject out-of-range route stamp")
	var free=Run.new(p.data.options,4,7,true,0,7)
	free.traffic.clear()
	ticks(free,600)
	var free_profile=Profile.new("user://car-world-%d.json"%Time.get_ticks_usec())
	free_profile.record(free)
	check(free_profile.data.stamps.is_empty() and free_profile.data.records.size()==1 and "Car World" in free_profile.recent_key,"park free roam is separate")
	DirAccess.remove_absolute(free_profile.file)
	var f = FileAccess.open(file,FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	p=Profile.new(file)
	check(p.data.records.size()==35 and p.warning=="Restored backup","recovered save")
	for suffix in ["",".tmp",".bak",".damaged"]:
		if FileAccess.file_exists(file+suffix): DirAccess.remove_absolute(file+suffix)
	r = Run.new(Profile.DEFAULTS,4,4,true,0,8)
	r.start=0
	for j in 3600:
		ticks(r,60,true,false,sin(j*0.4)*0.24,false,j%13==0)
		r.events.clear()
	check(not r.finished and r.elapsed==216000 and r.active>120000,"one hour simulated")
	check(r.traffic.size()==6 and is_finite(r.distance),"bounded traffic")
	print("Free Roam: ",r.elapsed," ticks, ",r.stats.hits," impacts, ",r.path," m")
	r=test_run()
	ticks(r,72000,false)
	check(r.world==0 and r.elapsed==72000 and r.active==0,"two complete cycles")
	var sound = Sound.new()
	sound.queue=[]
	var last = -1
	for i in 2:
		var songs = []
		for j in 20:
			sound.skip()
			check(sound.track!=last and not songs.has(sound.track),"track shuffle")
			songs.append(sound.track)
			last=sound.track
	sound.free()
	check(Vinyl.SHAPES.size()==20 and Vinyl.NUMBERS.size()==12,"vinyl catalogue")
	for symbol in Vinyl.SHAPES:
		var sticker=Vinyl.icon(symbol)
		check(sticker!=null and sticker.get_width()==256,"sticker texture "+symbol)
	print(assertions," checks, ",failures," failures")
	quit(int(failures>0))
