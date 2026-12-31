extends Node
# Original editable procedural score and synthesizer, CC0-1.0. No samples.
const SONGS = [
	["Pier Parade",144,0,[0,4,2,5,4,1,3,2]],["Apple Skip",152,2,[4,3,1,2,0,5,2,3]],
	["Glider",138,5,[0,2,6,5,3,5,2,4]],["Little Sail",148,7,[1,3,4,1,2,3,0,2]],
	["Paint Pots",154,0,[0,0,4,3,5,3,1,3]],["Hopping Hills",146,4,[3,2,0,4,2,3,1,5]],
	["Pocket Drum",142,7,[5,3,4,0,3,2,1,4]],["Lime Twist",150,2,[0,3,0,5,1,2,1,4]],
	["Blue Kite",140,5,[2,4,3,6,3,4,1,0]],["Loop Lights",148,7,[1,0,5,3,2,1,4,3]],
	["Puddle Pop",156,3,[4,1,2,5,3,2,0,4]],["Radar",146,0,[2,5,3,0,2,4,1,5]],
	["Tiny Keys",144,4,[0,3,2,4,1,5,4,0]],["Cloud Train",136,2,[4,2,5,3,0,2,6,3]],
	["Meadow Dash",152,0,[2,1,0,2,3,6,4,5]],["Cable Cars",142,7,[1,3,2,4,6,5,0,3]],
	["Sunset Rally",138,5,[3,4,1,5,3,2,4,0]],["Lanterns",150,3,[5,2,3,0,4,3,1,2]],
	["Star Ferry",146,0,[0,5,4,2,6,2,4,1]],["Bay Sprint",154,7,[2,0,3,5,4,3,0,1]]
]
var prefs
var queue
var bank = {}
var server
var loaded={}
var cache=""
var backend="Godot"
const Voice=preload("fmod_voice.gd")
var engine
var rush
var skid
var road_noise
var brake_noise
var old_mute = false
var closing=false
var track = -1
var beat = 0
var remaining = 0.0
var paused = false
var grid_mix=false
# Garage order. Each model has a different recorded engine. The WAV suffixes
# select the body, load and mechanical detail edits of that recording.
# See assets/Engine-Recordings.txt for the source vehicles and credits.
const MOTORS=["hatch","suv","truck","sedan","van","gt","formula","scala","creta"]
# Compress the playback range around the 2400 RPM edit. This avoids
# slowing mechanical transients to a crawl at idle or squealing on boost.
const REV_EXPONENT=[.68,.61,.55,.73,.53,.78,.80,.70,.60]
const TRIM_DB=[0.,0.,1.,0.,1.,-1.,-4.,0.,0.]
const SHIFT_SCALE=[1.08,.88,.73,.98,.82,1.16,1.32,1.03,.92]
# Reverse, neutral, then 1–6. Each gear has its own mesh ratio, gearbox
# level and intake gain. Gear and RPM both come from the dashboard simulation.
const MESH_RATIO=[1.36,1.,.68,.81,.93,1.04,1.14,1.22]
const MESH_DB=[-35.,-80.,-36.,-37.,-38.,-39.,-40.,-41.]
const INTAKE_DB=[-29.,-80.,-25.,-24.,-24.,-25.,-26.,-27.]
# A quick throttle blip on sports cars, a slower swell on heavier cars.
# Peak RPM and time to peak (fraction of the entrance).
const GROWL_PEAK=[2900.,2600.,2350.,2800.,2500.,3500.,3850.,3050.,2700.]
const GROWL_RISE=[.26,.34,.39,.29,.33,.21,.18,.25,.31]
var growl_length=0.
var growl_age=0.
var throttle_mix=0.
var last_drive_tick=-1
var vehicle=0
var load_motor
var gearbox
var ambience
var outgoing
var bed_mix=1.
var changing=false
var fading_track=-1
var fading_beat=0
var fading_wait=0.0
var blend=3.0
var seed_audio = RandomNumberGenerator.new()

# Keep only paths in script constants so shutdown can release every clip.
const HORNS=["horn","pair","touring","creta","coach"]
const BEDS=["surf","meadow","woods","town","snow","candy","park"]
const DRIVING={
	"hit":"res://assets/driving/impact.wav",
	"bumper":"res://assets/driving/bumper.wav",
	"flecks":"res://assets/driving/flecks.wav",
	"grind":"res://assets/driving/grind.wav",
	"wake":"res://assets/driving/wake.wav",
	"candy":"res://assets/driving/candy.wav",
	"park":"res://assets/driving/park.wav",
	"pair":"res://assets/driving/pair.wav",
	"touring":"res://assets/driving/touring.wav",
	"creta":"res://assets/driving/creta.wav",
	"coach":"res://assets/driving/coach.wav",
	"scrape":"res://assets/driving/scrape.wav",
	"horn":"res://assets/driving/horn.wav",
	"shift":"res://assets/driving/shift.wav",
	"stripe":"res://assets/driving/stripe.wav",
	"tire":"res://assets/driving/tire.wav"
}
func sample(kind):
	if bank.has(kind): return bank[kind]
	if kind.begins_with("engine_"):
		bank[kind]=load("res://assets/engines/"+kind.trim_prefix("engine_")+".wav")
		return bank[kind]
	if DRIVING.has(kind):
		bank[kind]=load(DRIVING[kind])
		return bank[kind]
	var wav = AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var buf = PackedByteArray()
	var frames={"shuffle":1984,"kick":6174,"snare":4410,"hat":1984,"clap":3969,"bass":7056,"chop":3528,"lead0":15876,"lead1":13230,"lead2":17640,"lead3":11025,"lead4":15435}.get(kind,22050)
	buf.resize(2*frames)
	var last = 0.0
	for i in frames:
		var t = i/22050.0
		var a = t*TAU*220
		var y = sin(a)
		match kind:
			"kick":
				# A short attack sweeps down into a rounded 58 Hz kick.
				y=sin(TAU*(58*t+2.25*(1-exp(-72*t))))*exp(-15*t)
			"snare","hat","clap":
				var noise=seed_audio.randf_range(-1,1)
				var high=noise-last
				last=lerpf(last,noise,.78)
				if kind=="snare": y=(high*.43+sin(TAU*194*t)*.59)*exp(-22*t)
				elif kind=="hat": y=(high*.39+sin(a*21)*.14)*exp(-48*t)
				else: y=high*.42*exp(-21*t)*(.58+.42*cos(TAU*76*t))
			"bass":
				y=(.68*sin(a*.5)+.22*sin(a)+.12*sin(a*1.5))*minf(1,t*240)*exp(-7*t)
			"chop":
				y=(.47*sin(a)+.28*sin(a*1.997)+.14*sin(a*3)+.11*sin(a*4.01))*minf(1,t*180)*exp(-13*t)
			"lead0","lead1","lead2","lead3","lead4":
				# Different timbres for the five groups of four songs.
				var phase=a+.018*sin(TAU*5*t)
				match kind:
					"lead0": y=.47*sin(phase)+.26*sin(phase*2.006)+.18*sin(phase*3.01)+.08*sin(phase*4)
					"lead1": y=.76*sin(phase+.69*sin(a*2)*exp(-9*t))+.2*sin(phase*3)
					"lead2": y=.61*sin(phase)+.27*sin(phase*1.998)+.09*sin(a*5.02)*exp(-14*t)
					"lead3": y=.48*sin(phase)+.30*sin(phase*1.012)+.2*sin(a*3)
					"lead4": y=.57*sin(phase+.35*sin(a))+.24*sin(phase*2.01)+.17*sin(a*4)
				y*=minf(1,t*125)*exp(-5.5*t)
			"shuffle":
				# A short filtered paper swish and two card edges flicking past.
				var noise=seed_audio.randf_range(-1,1)
				last=lerpf(last,noise,0.42)
				var edge=maxf(t-0.026,0.0)
				var flick=sin(TAU*1250*t)*exp(-t*180)+sin(TAU*865*edge)*exp(-edge*160)
				y=(noise-last)*0.55*sin(PI*i/frames)*exp(-t*15)+flick*0.43
			"wind","tap","skid":
				last = lerpf(last,seed_audio.randf_range(-1,1),0.22)
				y = last
				if kind=="skid": y += 0.26*sin(4*a+sin(0.05*a)*1.5)
				if kind=="tap": y *= exp(-t*53)
			"surf","meadow","woods","town","snow":
				var idx=["surf","meadow","woods","town","snow"].find(kind)
				last=lerpf(last,seed_audio.randf_range(-1.0,1.0),[0.18,0.08,0.11,0.05,0.035][idx])
				y=last*0.86
				if idx==1: y+=sin(a*12)*pow(maxf(0.0,sin(TAU*12*t)),4.0)*0.045
				if idx==2: y+=sin(a*1.75+sin(t*TAU)*4.0)*pow(maxf(0.0,sin(TAU*t)),3.0)*0.1
				if idx==3: y+=sin(a*0.5)*0.08
				if idx==4: y+=sin(a*1.0+sin(TAU*t)*10.0)*0.035
			_:
				var harmonics = [0.25,0.5,0.12,0.33,0.08][int(kind)]
				y = (y*0.66+harmonics*sin(a*2+sin(a*3)*0.24))*minf(t*70,1)*exp(-(8.0-int(kind))*t)*(1-t)
		if frames<22050: y*=minf(1.0,(frames-i)/280.0)
		buf.encode_s16(i*2,int(clampf(y,-1,1)*32000))
	wav.data = buf
	if kind in ["wind","skid","surf","meadow","woods","town","snow"]:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = 22050
	bank[kind] = wav
	return wav

func shutdown():
	if closing: return
	closing=true
	set_process(false)
	for player in get_children():
		player.stop()
		player.stream=null
		player.queue_free()
	bank.clear()
	if server:
		server.update()
		for path in loaded: server.unload_file(path)
		loaded.clear()

func drain():
	# Let the mixer retire stopped streams, even when the last frame stalled.
	var until=Time.get_ticks_msec()+200
	while Time.get_ticks_msec()<until:
		await get_tree().process_frame
	await get_tree().process_frame

func play(kind,pitch,db,music=false):
	# Timer callbacks and shuffle animations can outlive the close request.
	if closing: return
	if prefs.mute and not kind.begins_with("engine_") and kind not in BEDS and kind not in ["wind","skid"]: return
	var clip=sample(kind)
	var gain=db+linear_to_db(maxf(0.0001,(prefs.music if music else prefs.sound)/100.0))
	if server:
		var voice=Voice.new()
		voice.mixer=self
		voice.stream=clip
		voice.muted=prefs.mute
		voice.pitch_scale=pitch
		voice.volume_db=gain
		voice.cursor="-"+str(get_child_count())
		add_child(voice)
		if voice.play(): return voice
		voice.free()
		backend="FMOD + Godot"
	var n = AudioStreamPlayer.new()
	add_child(n)
	n.stream = clip
	n.pitch_scale = pitch
	n.volume_db = gain
	n.finished.connect(n.queue_free)
	n.play()
	return n

func setup(options,bag):
	prefs = options
	cache=preload("install_paths.gd").data_dir().path_join("Sound")
	if Engine.has_singleton("FmodServer") and DisplayServer.get_name()!="headless" and DirAccess.make_dir_recursive_absolute(cache)==OK:
		server=Engine.get_singleton("FmodServer")
		get_parent().add_child(ClassDB.instantiate("FmodListener3D"))
		backend="FMOD"
		print("FMOD audio ready")
	old_mute=not prefs.mute
	queue = bag
	seed_audio.seed = 121
	for kind in ["0","1","2","3","4","lead0","lead1","lead2","lead3","lead4","bass","chop","kick","snare","hat","clap","hit","tap","surf","meadow","woods","town","snow","shuffle"]: sample(kind)
	for kind in DRIVING:
		if OS.has_feature("web") and kind in ["candy","park"]: continue
		sample(kind)
	gearbox=play(motor_key("mesh"),1,-80)
	load_motor=play(motor_key("intake"),1,-80)
	ambience=play("surf",1,-80)
	outgoing=play("surf",1,-80)
	engine = play(motor_key("exhaust"),1,-80)
	rush = play("wind",1,-80)
	skid = play("skid",1,-80)
	road_noise = play("wind",0.53,-80)
	brake_noise = play("wind",1.7,-80)
	skip()

func skip():
	if track>=0:
		fading_track=track
		fading_beat=beat
		fading_wait=remaining
		blend=0.0
	if queue.is_empty():
		for i in SONGS.size(): queue.append(i)
		queue.shuffle()
		if queue.back()==track: queue.reverse()
	track = int(queue.pop_back())
	beat = 0
	remaining = 0

func _process(dt):
	if server: server.update()
	if old_mute!=prefs.mute:
		for voice in get_children():
			if voice is Voice:
				voice.muted=prefs.mute
				voice.apply_gain()
		AudioServer.set_bus_mute(0,prefs.mute)
		old_mute=prefs.mute
	if growl_length>0: update_growl(dt)
	if grid_mix or paused or prefs.mute or not prefs.music: return
	blend=minf(3.0,blend+dt)
	if blend<3.0 and fading_track>=0:
		fading_wait-=dt
		if fading_wait<=0:
			fading_wait+=30.0/SONGS[fading_track][1]
			note(fading_track,fading_beat,cos(blend*PI/6.0))
			fading_beat+=1
	remaining-=dt
	if remaining>0: return
	remaining+=30.0/SONGS[track][1]
	note(track,beat,sin(blend*PI/6.0))
	beat+=1
	if beat>=256: skip()

func _exit_tree():
	if server:
		for path in loaded: server.unload_file(path)
		loaded.clear()
		server=null

func note(track_id,beat_id,gain):
	var song=SONGS[track_id]
	var bar = int(beat_id/8.0)
	var step = beat_id%8
	var chord = [[0,3,5,4],[0,5,1,4],[3,0,4,5],[0,2,3,1]][track_id%4][bar%4]
	var degree = (song[3][step]+chord+(2 if bar%8==7 else 0))%10
	var semis = [0,2,4,5,7,9,11,12,14,16]
	var kind = "lead"+str(int(track_id/4.0))
	if gain<0.01: return
	var db=linear_to_db(gain)
	# Keep the original song motifs and shuffled playlist. Each group
	# gets its own rhythm, with a lift and a fill every eight bars.
	var groove=track_id%4
	var fill=bar%8==7
	var lift=bar%16>=8
	var root_pitch=pow(2,(song[2]+semis[chord])/12.0)
	var lead=pow(2,(song[2]+semis[degree])/12.0)
	var kicks=[[0,2,4,6],[0,3,4,7],[0,1,4,5],[0,3,4,6]]
	if step in kicks[groove]: play("kick",1.0,-8+db,true)
	if step in [2,6]:
		play("snare",1.0+groove*.045,-12+db,true)
		if lift: play("clap",1.1,-14+db,true)
	if step%2 or lift: play("hat",.91 if step%2 else 1.17,(-16 if step%2 else -22)+db,true)
	if fill and step>=5:
		play("snare",.85+(step-5)*.21,-12+db,true)
		return
	if step in [0,3,4,7]:
		play("bass",root_pitch*(1.5 if step==7 else 1.0),-10+db,true)
	if step%2==0 or (step+bar+track_id)%3==0:
		play(kind,lead,-10+db,true)
		if lift and step in [0,4]: play("chop",lead*2,-17+db,true)
	elif step%2 and (lift or groove==1):
		play("chop",root_pitch*1.5,-16+db,true)
		play("chop",root_pitch*2,-19+db,true)

func horn(id):
	play(HORNS[id],1.,-10)

# The solver supplies approach speed in m/s, before recoil and braking.
# One event per damage pulse, even when the render loop draws several frames.
func contact(event,r):
	var speed=r.scrape_speed if r and r.scrape_tick==r.elapsed else 12.
	var severity=clampf(r.damage_amount/80.,0.,1.) if r else .45
	var strain=smoothstep(0.,32.,speed)
	var pitch=lerpf(.88,1.1,SHIFT_SCALE[vehicle]-.62)*seed_audio.randf_range(.965,1.035)
	match event:
		"scrape":
			play("grind",.92+.16*strain,-24.+9.*strain)
			if speed>6.: play("scrape",pitch,-25.+7.*strain)
		"bump":
			play("bumper",pitch,-18.+7.*severity)
			if severity>.35: play("flecks",pitch,-26.+5.*severity)
		"hit":
			play("hit",pitch,-11.+3.*strain)
			play("flecks",pitch,-21.)

func fx(event,gear=0,r=null):
	match event:
		"repair": play("2",2.25,-14)
		"stop": play("stripe",.75,-17)
		"hard_stop": play("tire",seed_audio.randf_range(.91,1.06),-15)
		"lane": play("stripe",seed_audio.randf_range(1.19,1.37),-25)
		"engage": play("shift",.74*SHIFT_SCALE[vehicle],-22)
		"upshift": play("shift",(.94+.043*gear)*SHIFT_SCALE[vehicle],-21)
		"downshift": play("shift",(.84+.034*gear)*SHIFT_SCALE[vehicle],-24)
		"shuffle": play("shuffle",seed_audio.randf_range(0.94,1.09),-12)
		"stamp": play("1",2.75,-12)
		"level": play("3",3.0,-11)
		"scrape","bump","hit": contact(event,r)
		"go","finish": play("0",3.0,-8)
		"tick": play("2",1.5,-10)
		"pass","full": play("3",4.0,-14)
		_: play("tap",1.65,-8)

func motor_key(layer):
	return "engine_"+MOTORS[vehicle]+"_"+layer

func change_motor(voice,layer):
	voice.volume_db=-80
	voice.stream=sample(motor_key(layer))
	voice.play()

func select_motor(model):
	if model==vehicle: return
	vehicle=model
	change_motor(engine,"exhaust")
	change_motor(load_motor,"intake")
	change_motor(gearbox,"mesh")

func silence_motor():
	last_drive_tick=-1
	throttle_mix=0.
	growl_length=0.
	engine.volume_db=-80
	load_motor.volume_db=-80
	gearbox.volume_db=-80

func recorded_pitch(model,rpm):
	return pow(clampf(rpm,850.,7000.)/2400.,REV_EXPONENT[model])

func set_revs(rpm):
	var pitch=recorded_pitch(vehicle,rpm)
	engine.pitch_scale=pitch
	load_motor.pitch_scale=pitch

func growl(model,duration=1.15):
	if closing: return
	silence_motor()
	if prefs.mute or not prefs.sound or paused: return
	select_motor(model)
	growl_length=duration
	growl_age=0.
	update_growl(0.)

func update_growl(dt):
	growl_age+=dt
	if growl_age>=growl_length or prefs.mute or not prefs.sound or paused:
		silence_motor()
		return
	# Reuse the driving voices. A new selection replaces the old rev immediately.
	var t=growl_age/growl_length
	var rise=GROWL_RISE[vehicle]
	var throttle=smoothstep(0.,rise,t)*(1.-smoothstep(rise,.69,t))
	var rev=smoothstep(0.,rise,t)*(1.-smoothstep(rise,.95,t))
	# On the grid the cars are moving. Hold revs until the next cut.
	var peak=GROWL_PEAK[vehicle]*(1.24 if grid_mix else 1.)
	set_revs(lerpf(1350. if grid_mix else 950.,peak,rev))
	var envelope=smoothstep(0.,.055,t)*(1.-smoothstep(.83 if grid_mix else .61,1.,t))
	var db=linear_to_db(maxf(.0001,envelope*prefs.sound/100.))+TRIM_DB[vehicle]
	engine.volume_db=db-17.+4.*rev
	load_motor.volume_db=db-32.+10.*throttle

func mix_motor(r,db):
	if r and r.start and growl_length>0 and r.model==vehicle: return
	if r: select_motor(r.model)
	growl_length=0.
	if not r or db<=-70:
		silence_motor()
		return
	db+=TRIM_DB[vehicle]
	var slot=r.gear+1
	var revs=clampf((r.rpm-850.)/6100.,0.,1.)
	var clutch=sin(PI*r.shift_ticks/10.)
	var driving=(r.throttle or r.gear<0) and not r.braking
	# Follow pedal changes over several physics ticks, independently of
	# display refresh. A new drive or a resume starts at its current load.
	var target=1. if driving else 0.
	if last_drive_tick<0 or r.elapsed<last_drive_tick:
		throttle_mix=target
	else:
		var ticks=maxi(0,r.elapsed-last_drive_tick)
		throttle_mix=move_toward(throttle_mix,target,ticks/(5. if driving else 8.))
	last_drive_tick=r.elapsed
	var cruise=smoothstep(.86,1.,r.base/r.speed_cap())*(1.-r.boost_power)
	set_revs(r.rpm)
	gearbox.pitch_scale=engine.pitch_scale*MESH_RATIO[slot]
	engine.volume_db=db-19.+5.*revs-2.5*clutch-lerpf(3.,2.5*cruise,throttle_mix)
	load_motor.volume_db=db+INTAKE_DB[slot]+2.*revs-7.*clutch-lerpf(14.,8.*cruise,throttle_mix) if r.gear else -80.
	gearbox.volume_db=db+MESH_DB[slot]-10.*clutch-lerpf(5.,4.*cruise,throttle_mix) if r.gear else -80.

var rivals=[]
var previous_gaps=[]
var previous_field=0
func mix_rivals(r,db):
	var racing=r!=null and r.entrant>=0 and db> -70
	# Track a crossing across rendered frames, including skipped physics ticks.
	if not racing or previous_field!=r.get_instance_id():
		previous_gaps.clear()
		previous_field=r.get_instance_id() if racing else 0
	if racing and rivals.is_empty():
		for t in r.traffic: rivals.append(play("engine_"+MOTORS[t.model]+"_exhaust",1.,-80))
	for i in rivals.size():
		var voice=rivals[i]
		if not racing or i>=r.traffic.size():
			voice.volume_db=-80
			continue
		var t=r.traffic[i]
		var lateral=absf(t.x-r.x)
		var distance=Vector2(t.d,lateral).length()
		var speed=r.speed/3.6-t.v
		var old=previous_gaps[i] if i<previous_gaps.size() else t.d
		if i>=previous_gaps.size(): previous_gaps.append(t.d)
		previous_gaps[i]=t.d if not t.hidden else 0.
		if t.hidden or distance>=55.:
			voice.volume_db=-80
			continue
		if old*t.d<0. and absf(old-t.d)<12. and lateral<6. and absf(speed)>5.:
			play("wake",clampf(.87+absf(speed)*.009,.9,1.32),-17.-lateral)
		var clip=sample("engine_"+MOTORS[t.model]+"_exhaust")
		if voice.stream!=clip:
			voice.volume_db=-80
			voice.stream=clip
			voice.play()
		# Project velocity onto the listener axis for a smooth Doppler shift.
		# Spread the pitch transition over a car length at close passes.
		var closing_speed=clampf(speed*t.d/maxf(distance,4.),-34.,34.)
		voice.pitch_scale=recorded_pitch(t.model,t.rpm)*343./(343.-closing_speed)
		var fade=18.*smoothstep(40.,55.,distance)
		voice.volume_db=maxf(-80.,db+TRIM_DB[t.model]-31.-distance*.65-fade)

func drive(r):
	if closing: return
	var db = -80.0 if prefs.mute or not prefs.sound or not r or r.recovery or r.start or paused else linear_to_db(maxf(0.001,prefs.sound/100.0))
	mix_motor(r,db)
	mix_rivals(r,db)
	road_noise.volume_db = db-44.+14.*smoothstep(0.,180.,absf(r.speed)) if r and absf(r.speed)>1. else -80.
	brake_noise.volume_db=db-24+linear_to_db(clampf(absf(r.speed)/40.,.04,1.)) if r and r.braking else -80
	rush.volume_db = db-21+linear_to_db(maxf(.001,r.boost_power)) if r and r.boost_power>0 else -80
	if not r:
		ambience.volume_db=-80
		outgoing.volume_db=-80
		bed_mix=1.
		skid.volume_db=-80
		return
	var region=r.tour.BIOMES[r.tour.region] if r.tour else [0,1,2,3,4,0,5,6][r.route]
	var bed=sample(BEDS[region])
	if ambience.stream!=bed:
		var previous=ambience
		ambience=outgoing
		outgoing=previous
		bed_mix=1. if outgoing.volume_db<=-80 else (1.-bed_mix if ambience.stream==bed else 0.)
		if ambience.stream!=bed:
			ambience.volume_db=-80
			ambience.stream=bed
			ambience.play()
	var covered=r.tour.enclosure() if r.tour else 0.
	bed_mix=minf(1.,bed_mix+get_process_delta_time()*1.25)
	# Covered passes damp outdoor sounds and bring out drivetrain resonance.
	if db> -70 and covered>0.:
		engine.volume_db+=2.8*covered
		gearbox.volume_db+=3.*covered
		road_noise.volume_db+=6.*covered
	var time=r.world/60.0
	var dusk=1-smoothstep(0,90,time)+smoothstep(300,390,time)
	var target=db-29.0+(dusk*6 if region in [1,2] else -dusk*4)-12.*covered
	ambience.volume_db=maxf(-80.,target+linear_to_db(sqrt(bed_mix)))
	outgoing.volume_db=maxf(-80.,target+linear_to_db(sqrt(1.-bed_mix)))
	ambience.pitch_scale=.965+.048*sin(time*TAU/40)+(.012*(r.tour.region%4) if r.tour else 0.)
	brake_noise.pitch_scale=.62+absf(r.speed)*.009
	skid.volume_db=move_toward(skid.volume_db,-80.0,get_process_delta_time()*210) if db> -70 else -80
	road_noise.pitch_scale = [0.43,0.55,0.62,0.72,0.85,0.59,0.77][region]+absf(r.speed)*0.005
	var stress=maxf(absf(r.chassis.slip),absf(r.steer)*.48)
	if r.braking: stress=maxf(stress,.55)
	var scrub=smoothstep(.26,.87,r.speed/r.CAPS[r.level])*smoothstep(.12,.76,stress)
	if scrub>.002:
		skid.volume_db=db-21.+linear_to_db(scrub)
		skid.pitch_scale=(.79 if r.braking else 1.)+.23*scrub
