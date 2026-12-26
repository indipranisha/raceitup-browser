extends SceneTree
const Run = preload("res://src/run.gd")
const Profile = preload("res://src/profile.gd")
const Badge = preload("res://src/badges.gd")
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

func test_scaling():
	var q=preload("res://src/graphics.gd").new()
	q.configure(0,"Apple M3 Max")
	check(q.tier==3,"high on graphics adapter")
	for i in 260: q.sample(1.0/30)
	check(q.tier==2,"sustained slow frames reduce quality")
	for i in 200: q.sample(1.0/25)
	check(q.tier==1,"fallback to Low")
	q.configure(0,"llvmpipe")
	check(q.tier==1,"software adapter")
	q.configure(0,"Intel Iris")
	check(q.tier==2,"integrated adapter")
	for i in 780: q.sample(1.0/60)
	check(q.tier==3,"raise quality after sustained headroom")
	for tier in [1,2,3]:
		q.configure(tier,"GPU")
		var count=0
		for frame in 600:
			q.sample(1.0/30)
			if q.mirror_tick(1.0/30): count+=1
		check(q.tier==tier and count>=300,"manual preset with live mirror")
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
						if r.recovery: break
					check(r.recovery==240 and r.stats.hits==1 and r.speed==0,"contact %d/%d/%d/%d"%[camera,player,other,approach])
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
		check(r.recovery>0,"side swipe during turn")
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
	check(not test_run().result().has("score"),"lap keeps finish metric")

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
	var peaks=0
	for tick in 300:
		if r.protection_strength()>.999: peaks+=1
		ticks(r,1)
	check(peaks==75 and r.protection_strength()==0,"15 paint blinks per second for five seconds")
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
	var r=test_run()
	check(r.gear_label()=="N","neutral before start")
	var gears=[]
	for tick in 270:
		ticks(r,1)
		if r.gear not in gears: gears.append(r.gear)
		check(r.rpm>=850 and r.rpm<8000,"rpm range")
	check(gears==[1,2,3,4,5,6] and r.events.count("engage")==1 and r.events.count("upshift")==5,"all six gears")
	ticks(r,120,true,false,0,true)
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
		check(clip.format==AudioStreamWAV.FORMAT_16_BITS and clip.get_length()>.15 and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED,kind+" native PCM")

func _initialize():
	test_transmission()
	test_lane_control()
	test_players()
	test_music()
	test_laps()
	test_ramp()
	test_free_roam()
	test_contacts()
	test_scaling()
	var r = test_run()
	ticks(r,150)
	check(absf(r.speed-80)<0.001,"acceleration")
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
	r.traffic.append({"d":0,"v":0,"x":-5.25,"lane":0,"turn":0,"pass":false,"gap":100})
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
	for j in 3:
		var img = Image.new()
		var bytes = Marshalls.base64_to_raw(Badge.render(Badge.generate(j,j,"ef3240")))
		check(img.load_png_from_buffer(bytes)==OK and img.get_width()==256,"generated badge")
	print(assertions," checks, ",failures," failures")
	quit(int(failures>0))
