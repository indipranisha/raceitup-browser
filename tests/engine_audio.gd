extends SceneTree
# Run headless for Godot audio, or on a desktop renderer for FMOD.
const Sound=preload("res://src/sound.gd")
const Run=preload("res://src/run.gd")
const Profile=preload("res://src/profile.gd")
const Car=preload("res://src/car.gd")
var failures=0

func _initialize():
	exercise.call_deferred()

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func exercise():
	var sound=Sound.new()
	root.add_child(sound)
	var opts=Profile.DEFAULTS.duplicate()
	opts.music=0
	opts.sound=25
	opts.mute=false
	sound.setup(opts,[])
	var voices=[sound.engine,sound.load_motor,sound.gearbox]
	var channels=voices+[sound.road_noise,sound.brake_noise,sound.rush,sound.skid,sound.ambience,sound.outgoing]
	var seen={}
	check(Car.TYPES.size()==Sound.MOTORS.size(),"model coverage")
	for model in Car.TYPES.size():
		var r=Run.new(opts,4,0,true,0,42,model)
		sound.growl(model)
		sound.update_growl(sound.growl_length*Sound.GROWL_RISE[model])
		sound.drive(r)
		check(sound.vehicle==model and sound.engine.stream==sound.sample(sound.motor_key("exhaust")),"entrance model")
		check(sound.engine.volume_db> -80 and sound.load_motor.volume_db> -80 and sound.gearbox.volume_db<=-80,"stationary rev during countdown")
		check(sound.engine.volume_db>=sound.load_motor.volume_db+6.,"exhaust leads the entrance rev")
		var peak=sound.engine.pitch_scale
		sound.update_growl(.55)
		check(sound.engine.pitch_scale<peak,"growl settles")
		sound.update_growl(1.)
		check(voices.all(func(v): return v.volume_db<=-80),"growl ends")
		r.start=0
		sound.drive(r)
		await create_timer(.04).timeout
		for voice in voices:
			var clip=voice.stream
			check(clip.loop_mode==AudioStreamWAV.LOOP_FORWARD and clip.format==AudioStreamWAV.FORMAT_16_BITS,"PCM loop")
			check(voice.playing and (not sound.server or voice.channel.is_playing()),"live channel")
			var id=hash(clip.data)
			check(not seen.has(id),"unique layer for "+Car.TYPES[model])
			seen[id]=true
		check(sound.gearbox.volume_db<=-80 and sound.engine.volume_db> -80,"idle")
		var idle=sound.engine.pitch_scale
		check(idle>=.42 and idle<.65,"recorded idle rate")
		for rpm in [2400.,5000.,7000.]:
			r.rpm=rpm
			sound.drive(r)
			check(sound.engine.pitch_scale>idle and sound.engine.pitch_scale<2.4,"bounded rev range")
			if rpm==2400.: check(is_equal_approx(sound.engine.pitch_scale,1.),"recorded reference rate")
		var ratios=[]
		for g in [-1,1,2,3,4,5,6]:
			r.gear=g
			r.elapsed+=8
			r.rpm=3600.
			r.speed=-12 if g<0 else r.speed_cap()*(.08+.16*(g-1))
			r.throttle=g>0
			r.shift_ticks=0
			sound.drive(r)
			check(sound.engine.pitch_scale>idle and sound.gearbox.volume_db> -80,"rev and mesh")
			check(sound.engine.pitch_scale==sound.load_motor.pitch_scale,"intake follows the same crank")
			check(sound.engine.volume_db>=sound.load_motor.volume_db+5.,"exhaust leads under load")
			check(sound.engine.volume_db>=sound.gearbox.volume_db+15.,"gear noise stays in the background")
			check(not ratios.has(sound.gearbox.pitch_scale),"gear-specific ratio")
			ratios.append(sound.gearbox.pitch_scale)
			var open=sound.load_motor.volume_db
			r.shift_ticks=5
			sound.drive(r)
			check(sound.load_motor.volume_db<open,"clutch dip")
			if g>0:
				r.shift_ticks=0
				r.throttle=false
				r.elapsed+=1
				sound.drive(r)
				var easing=sound.load_motor.volume_db
				check(easing<open and easing>open-3.,"gradual lift")
				sound.drive(r)
				check(is_equal_approx(sound.load_motor.volume_db,easing),"same tick holds gain")
				r.elapsed+=7
				sound.drive(r)
				check(sound.load_motor.volume_db<easing and sound.throttle_mix==0.,"coasting")
				r.throttle=true
				r.elapsed+=2
				sound.drive(r)
				check(sound.throttle_mix>0. and sound.throttle_mix<1.,"gradual acceleration")
				r.elapsed+=3
				sound.drive(r)
				check(is_equal_approx(sound.load_motor.volume_db,open),"full load restored")
		# Check the actual pitch change at the First Drive upshift, including
		# the small speed drop that should leave sixth engaged.
		r=Run.new(opts,0,0,true,0,42,model)
		r.start=0
		r.throttle=true
		r.speed=71.
		for i in 40: r.transmission()
		sound.drive(r)
		var fifth_pitch=sound.engine.pitch_scale
		check(r.gear==5,"fifth before 72 km/h")
		for speed in [72.,71.,90.]:
			r.speed=speed
			r.base=speed
			for i in 40: r.transmission()
			sound.drive(r)
			check(r.gear==6 and sound.engine.pitch_scale<fifth_pitch,"lower pitch in sixth at %d km/h"%speed)
		check(absf(r.rpm-3000.)<1.,"First Drive cruising RPM")
		var steady=sound.load_motor.volume_db
		var steady_detail=sound.gearbox.volume_db
		var steady_pitch=sound.engine.pitch_scale
		r.traffic.clear()
		for i in 100: r.step(true,false,0.,false,true)
		sound.drive(r)
		check(sound.gearbox.volume_db>steady_detail,"mechanical detail returns under boost")
		check(sound.load_motor.volume_db>steady+5. and sound.engine.pitch_scale>steady_pitch,"Nitrox restores load")
		for i in 120: r.step(true,false,0.,false,false)
		sound.drive(r)
		check(is_equal_approx(sound.load_motor.volume_db,steady) and is_equal_approx(sound.engine.pitch_scale,steady_pitch),"settles after Nitrox")
		r.recovery=10
		sound.drive(r)
		check(voices.all(func(v): return v.volume_db<=-80),"repair")
		sound.drive(null)
		check(voices.all(func(v): return v.volume_db<=-80),"menus")
		await process_frame
	sound.growl(7)
	sound.growl(8)
	sound.update_growl(.2)
	check(sound.vehicle==8 and sound.get_child_count()==channels.size() and channels.all(func(v): return v.get_parent()==sound),"switch without stacking")
	opts.mute=true
	sound.update_growl(.05)
	check(sound.growl_length==0 and sound.engine.volume_db<=-80,"mute during entrance")
	opts.mute=false
	opts.sound=0
	sound.growl(3)
	check(sound.growl_length==0,"zero effects volume")
	check(seen.size()==27,"all engines")
	if sound.server: check(sound.backend=="FMOD","no fallback")
	print("Engine audio ",sound.backend," layers=",seen.size()," failures=",failures)
	sound.shutdown()
	await sound.drain()
	quit(int(failures>0))
