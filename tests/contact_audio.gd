extends SceneTree
# Run headless for the fallback, with a window for FMOD.
const Sound=preload("res://src/sound.gd")
const Field=preload("res://src/competition.gd")
const Profile=preload("res://src/profile.gd")
var failures=0
var mixer=Sound.new()

func _initialize():
	exercise.call_deferred()

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func latest(kind):
	for voice in mixer.get_children():
		if voice.stream==mixer.bank[kind] and voice.playing: return voice
	return null

func exercise():
	root.add_child(mixer)
	var opts=Profile.DEFAULTS.duplicate()
	opts.music=0
	opts.sound=24
	mixer.setup(opts,[])
	var f=Field.new(opts,4,0,9000,12,8,1,1)
	var r=f.cars[0]
	r.start=0
	r.speed=135.
	r.gear=3
	for rival in r.traffic: rival.hidden=true
	var car=r.traffic[0]
	car.hidden=false
	car.x=r.x+3.
	car.v=20.
	car.rpm=2400.
	car.d=4.
	mixer.drive(r)
	check(mixer.rivals.size()==3 and mixer.rivals[0].pitch_scale>1.,"approaching engine")
	check(not latest("wake"),"no wake at creation")
	car.d=-4.
	mixer.drive(r)
	check(mixer.rivals[0].pitch_scale<1. and latest("wake")!=null,"receding engine and passing air")
	var count=mixer.get_child_count()
	mixer.drive(r)
	check(mixer.get_child_count()==count,"no repeated pass effect")
	# Leave headroom above the -80 dB floor to measure the fade itself.
	opts.sound=100
	car.d=-40.
	mixer.drive(r)
	var nearby=mixer.rivals[0].volume_db
	car.d=-48.
	mixer.drive(r)
	var distant=mixer.rivals[0].volume_db
	check(distant<nearby-12. and distant> -80.,"distant rival fades before cutoff")
	opts.sound=24
	car.d=-55.
	mixer.drive(r)
	check(mixer.rivals[0].volume_db<=-80,"out of range")
	car.d=-.2
	car.x=r.x
	car.v=-55.
	mixer.drive(r)
	check(absf(mixer.rivals[0].pitch_scale-1.)<.02,"smooth close pass")
	mixer.paused=true
	mixer.drive(r)
	check(mixer.rivals.all(func(v): return v.volume_db<=-80),"paused field")
	mixer.paused=false
	r.speed=5.
	r.spark_contact(1,0.,2.)
	r.damage_amount=3
	mixer.fx("scrape",r.gear,r)
	check(latest("grind")!=null and not latest("scrape"),"slow scuff")
	r.spark_contact(-1,0.,28.)
	mixer.fx("scrape",r.gear,r)
	check(latest("scrape")!=null,"high speed grind")
	mixer.fx("bump",r.gear,r)
	check(latest("bumper")!=null and not latest("hit"),"light impact")
	r.damage_amount=90
	mixer.fx("hit",0,r)
	check(latest("hit")!=null and latest("flecks")!=null,"heavy impact and debris")
	check(mixer.backend==("Godot" if not mixer.server else "FMOD"),"no fallback mid-play")
	opts.mute=true
	count=mixer.get_child_count()
	mixer.fx("hit",0,r)
	mixer.drive(r)
	check(mixer.get_child_count()==count and mixer.rivals[0].volume_db<=-80,"muted contact")
	mixer.shutdown()
	await mixer.drain()
	check(mixer.get_child_count()==0,"shutdown")
	print("Contact audio ",mixer.backend," failures ",failures)
	quit(int(failures>0))
