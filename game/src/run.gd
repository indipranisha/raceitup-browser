extends RefCounted
# The simulation uses fixed 60 Hz ticks. Rendering, menus and audio never advance it.
const Tour=preload("tour.gd")
var tour
const Spec=preload("vehicle_spec.gd")
var model=0
var random_drive=false
var prev_distance=0.0
var prev_x=-5.25
const HZ = 60
const DT = 1.0 / HZ
const LENGTHS = [1000,2000,3000,5000] # metres along the road
const DEFAULT_LENGTH = 2000
const BOOST_RISE = 1.5
const BOOST_FALL = 1.2
const TRAFFIC_KMH = [49,63,77,91,105]
const CAPS = [90,120,150,180,210]
const BOOST_KMH = 60.0
const ACCEL_KMH_S = [24,26,28,30,32]
const FULL_SPEED = 300 # Dial range and unrestricted setting, above the 270 km/h peak.
const LIMITS=[35,45,55,65,75,90,105,120,FULL_SPEED]
const CRUISE = [35,42,56,63,77]
const LANES = [-5.25,-1.75,1.75,5.25]
const MAPS = ["Sunny Coast","Orchard Hills","Pine Valley","Rainbow Town","Snowcap Pass","World Tour","Candy Circuit","Car World"]
# Index 5 belongs to the open world in previous saves.
const COURSES=[0,1,2,3,4,6,7]
static func stamp(tier,course):
	# Preserve original tier-major stamps 0–24. Later courses get five IDs each.
	return 25+(course-6)*5+tier if course>=6 else tier*5+course

const LEVELS = ["First drive","Explorer","Cruiser","Racer","Champion"]
var opts: Dictionary
var level: int
var route: int
var finish_m: float
var roam: bool
var start = 180
var elapsed = 0
var active = 0
var world = 0
var shield = 0
var recovery = 0
var hidden = false
var finished = false
var boost_ramp=0.0
var boost_power=0.0
var base = 0.0
var speed = 0.0
# One transmission for engine sound, shift cues and both instrument clusters.
const SHIFT_KMH=[19.,36.,54.,76.,98.,FULL_SPEED]
var gear=0
var rpm=850.0
var shift_ticks=0
var stripe_ticks=0
var direction = 0.0
var x = -5.25
var distance = 0.0
var path = 0.0
var rolling = false
var last_safe = -5.25
var cruising = false
var boost = false
var locked = false
var braking = false
var fuel = 6000 # 60 units per percentage point avoids rounding at 60 Hz.
var lamps = false
var traffic = []
var rng = RandomNumberGenerator.new()
# Cosmetic draws must never affect traffic speed or lane selection.
var plate_rng = RandomNumberGenerator.new()
const CITIES = [
	"Mumbai", "Pune", "Delhi", "Kolkata", "Chennai", "Bengaluru", "Hyderabad", "Kochi",
	"Jaipur", "Lucknow", "Ahmedabad", "Bhopal", "Nagpur", "Indore", "Surat", "Patna",
	"Chandigarh", "Guwahati", "Srinagar", "Bhubaneswar", "Ranchi", "Panaji", "Shimla", "Nashik",
	"Agra", "Mysuru", "Amritsar", "Shillong", "Imphal", "Raipur", "Varanasi", "Madurai"
]
var weave_at = 600
var throttle = false
var previous_base = 0.0
const PREVIEW=[6.0,5.0,4.0,3.5,3.0]
var stats = {"peak":0.0,"split":0,"passes":0,"hits":0,"clean":0.0,"nitro":0}
var clean = 0.0
var steer = 0.0
var events = []

func _init(settings: Dictionary, tier:int, place:int, endless:bool, clock:int, seed_value:int,car_model:int=0):
	model=car_model
	opts = settings.duplicate()
	level = tier
	route = place
	roam = endless
	world = clock
	lamps = opts.auto_lights and (world < 45*HZ or world >= 345*HZ)
	finish_m = float(opts.get("length_m",DEFAULT_LENGTH))
	cruising = opts.cruise
	rng.seed = seed_value
	plate_rng.seed = seed_value ^ 0x504C4154
	for i in range(2+level):
		var lane = [2,1,3,0][i%4]
		var d = [115.0,64.0,149.0,102.0,-66.0,-112.0][i]
		traffic.append({"model":(i+1)%5,"d":d,"x":LANES[lane],"lane":lane,"v":0.0,"pass":false,"turn":0,"to":lane,"back":false,"gap":100.0})
		set_speed(traffic[-1])
		assign_plate(traffic[-1])

	if route==5: tour=Tour.new(self)

func assign_plate(t):
	var number=plate_rng.randi_range(100000,999999)
	while traffic.any(func(other): return other.get("number")==number):
		number=plate_rng.randi_range(100000,999999)
	t.number=number
	t.city=CITIES[plate_rng.randi_range(0,CITIES.size()-1)]

func set_speed(t):
	var v = TRAFFIC_KMH[level] / 3.6
	t.v = v * (rng.randf_range(0.55,0.90) if t.lane<2 else -rng.randf_range(0.54,0.88))

func crash():
	if shield or recovery or finished: return
	recovery = 240
	hidden = false
	locked = true
	stats.hits += 1
	clean = 0.0
	freeze_vehicle()
	events.append("hit")

func gear_label():
	return "R" if gear<0 else ("N" if gear==0 else str(gear))

func transmission():
	var previous=gear
	var v=absf(speed)
	if shift_ticks>0: shift_ticks-=1
	if stripe_ticks>0: stripe_ticks-=1
	if v<.1: gear=0
	elif speed<0: gear=-1
	else:
		gear=maxi(1,gear)
		while gear<6 and v>=SHIFT_KMH[gear-1]: gear+=1
		# Separate shift points prevent chatter on the speed boundary.
		while gear>1 and v<SHIFT_KMH[gear-2]-4.: gear-=1
	if gear!=previous and gear!=0:
		events.append("engage" if previous<=0 or gear<0 else ("upshift" if gear>previous else "downshift"))
		shift_ticks=10
	var target=850.
	if gear>0:
		target+=v/SHIFT_KMH[gear-1]*(5200. if gear<6 else 6240.)
	elif gear<0: target+=v*240.
	rpm=lerpf(rpm,target,.29)

func stripe(old_offset,offset):
	if stripe_ticks or absf(speed)<6 or not direction: return
	if floori(old_offset/3.5)!=floori(offset/3.5):
		events.append("lane")
		stripe_ticks=13

func freeze_vehicle():
	gear=0
	rpm=850.
	shift_ticks=0
	stripe_ticks=0
	throttle=false
	speed = 0
	base = 0
	boost = false
	boost_ramp=0.0
	boost_power=0.0
	steer = 0
	direction = 0
	braking = false

func step(forward:bool, backward:bool, turn:float, brake:bool, shift:bool):
	if finished: return
	prev_x=x
	prev_distance=distance
	if start:
		start -= 1
		if start%60 == 0: events.append("go" if not start else "tick")
		return
	elapsed += 1
	if recovery:
		if recovery==180: events.append("repair")
		recovery -= 1
		if recovery == 120:
			x = last_safe
			if tour: tour.restore(self)
			for t in traffic:
				if not tour and abs(t.d)<48:
					recycle(t)
		if recovery<=120 and recovery%60==0:
			events.append("go" if not recovery else "tick")
		if not recovery:
			shield = 300
			cruising = opts.cruise
		return
	world = (world+1)%36000
	if opts.auto_lights and world in [2700,20700]: lamps = world==20700
	var cap = minf(CAPS[level],opts.limit)
	throttle=forward
	var was_braking=braking
	if forward: cruising = opts.cruise
	if backward: cruising = false
	braking = brake or (forward and backward) or (backward and base>0) or (forward and base<0)
	if braking and not was_braking and absf(speed)>5:
		events.append("hard_stop" if absf(speed)>42 else "stop")
	var desired = 0.0
	if not brake and not (forward and backward):
		if forward: desired = cap
		elif backward: desired = -8
		elif cruising: desired = minf(cap,CRUISE[level])
	var safe = false
	if (level<2 or opts.assist or opts.get("slow",false)) and desired>0:
		for t in (tour.vehicles if tour else traffic):
			if tour:
				var delta=t.pos-tour.pos
				var ahead=delta.dot(Tour.facing(tour.yaw))
				if ahead>0 and ahead<maxf(16,(speed/3.6-t.v)*3.2+10) and t.v>0 and absf(tour.pos.length()-t.pos.length())<2.45 and absf(angle_difference(tour.yaw,Tour.angle(tour.pos)))<.38:
					desired=minf(desired,maxf(0,t.v*3.6+(ahead-10)*2))
					safe=true
				continue
			if t.v>0 and t.d>0 and t.d<maxf(16.0,(speed/3.6-t.get("velocity",t.v))*3.2+10) and abs(t.x-x)<2.2:
				desired = minf(desired,maxf(0,t.get("velocity",t.v)*3.6+(t.d-10)*2))
				safe = true
	# Throttle response stays independent of the selected top speed.
	var acceleration = ACCEL_KMH_S[level]
	var rate = 78 if brake else (48 if braking or safe or base<0 else (acceleration if desired else 10))
	if base*desired<0: desired = 0
	previous_base=base
	base = move_toward(base,desired,rate*DT)
	if not shift or not forward: locked = false
	elif braking or safe or backward: locked = true
	boost = forward and shift and not locked and 0<base and base<opts.limit and fuel>0
	# The button controls consumption immediately. Momentum eases in and
	# out on the same fixed clock, even on release or an empty tank.
	boost_ramp=move_toward(boost_ramp,1.0 if boost else 0.0,DT/(BOOST_RISE if boost else BOOST_FALL))
	boost_power=smoothstep(0.0,1.0,boost_ramp)
	# Each tier gains 60 km/h at its cap. Scale with forward speed so
	# launching, braking to a stop and reversing stay continuous.
	speed=minf(boosted_speed(base,boost_power),opts.limit)
	if boost:
		fuel = maxi(0,fuel-20)
		stats.nitro += 1
		if not fuel: locked = true
	elif speed>0 and fuel<6000 and not braking:
		fuel = mini(6000,fuel+5)
		if fuel==6000: events.append("full")
	transmission()
	var dz = speed*DT/3.6
	# Race progress is a position, not accumulated throttle or forward
	# travel. Backing up must cost the same metres on the way back.
	if not roam: dz=minf(dz,finish_m-distance)
	distance += dz
	if dz>0:
		active += 1
		path += dz
		clean += dz
		stats.clean = maxf(stats.clean,clean)
		stats.peak = maxf(stats.peak,speed)
		if not stats.split and distance>=500: stats.split = elapsed
		rolling = true
	steer = move_toward(steer,turn,DT*10.0)
	direction = steer*clampf(speed/14.0,-0.7,1.0)
	if tour:
		var old_radius=tour.pos.length()
		tour.drive(self,dz,turn)
		var ring=Tour.lane(tour.pos)
		if not tour.crossing and absf(old_radius-ring)<7 and absf(tour.pos.length()-ring)<7:
			stripe(old_radius-ring,tour.pos.length()-ring)
		if shield: shield-=1
		return
	var dx = (direction if turn or opts.assist else 0.0)*(3.9+absf(speed)*0.028)*DT
	if absf(x)<0.45: dx *= 0.65
	x += dx
	stripe(prev_x,x)
	if not turn and absf(speed)>1 and opts.assist:
		var nearest = LANES[clampi(floori((x+7)/3.5),0,3)]
		x = move_toward(x,nearest,DT*1.3)
	if absf(x)>7.25 and absf(speed)>22 and turn*x>0:
		crash()
	x = clampf(x,-7.25,7.25)
	update_traffic(dz)
	# Resolve swept contacts before awarding a finish on the same tick.
	if not roam and not recovery and distance>=finish_m:
		finished=true
		events.append("finish")
	if not recovery and x<0 and absf(x)<6.1:
		last_safe = LANES[0 if x< -3.5 else 1]
	if shield: shield -= 1

func recycle(t):
	assign_plate(t)
	var lane = rng.randi_range(0,3)
	var d = rng.randf_range(171,187)
	if route in [1,2,4] and sin((distance+d)/48.0)>0.48: d+=42
	if lane<2 and speed<12: d = -d
	# Keep reserve space behind any projected conflict instead of stacking vehicles.
	for attempt in 8:
		var blocked=false
		for other in traffic:
			if is_same(other,t) or (other.lane<2)!=(lane<2): continue
			if absf(other.d-d)<40.0: blocked=true
		if not blocked: break
		d+=signf(d)*41.0
	t.d = d
	t.old_d=d
	t.old_x=LANES[lane]
	t.lane = lane
	t.x = LANES[lane]
	t.turn = 0
	t.to = lane
	t.pass = false
	t.gap = 100
	set_speed(t)
	t.velocity=t.v

func boosted_speed(normal,power):
	return normal+BOOST_KMH*power*maxf(0.0,normal)/CAPS[level]

func open_lane(t):
	var preview=PREVIEW[level]
	# Bound average speed over the warning interval, assuming full throttle
	# and full boost. A slow car cannot reach its peak instantaneously.
	var mean_base=minf(CAPS[level],maxf(0.,base)+ACCEL_KMH_S[level]*preview*.5)
	var closing=maxf(0.0,minf(boosted_speed(mean_base,1.0),opts.limit)/3.6-t.v)
	if t.d<maxf(38,closing*preview): return false
	# Extra sight distance at the tops of hills on the climbing routes.
	if route in [1,2,4] and sin((distance+t.d*0.5)/48.0)>0.48: return false
	for other in traffic:
		if is_same(other,t): continue
		if other.turn: return false
		if (other.lane<2)!=(t.lane<2): continue
		var initial=other.d-t.d
		var final=initial+(other.get("velocity",other.v)-t.v)*5.0
		if initial*final<=0 or minf(absf(initial),absf(final))<30: return false
	return true

func indicator(t):
	if not t.turn: return 0
	var returning=t.back and t.turn<150
	var blink=t.turn%30>=15
	if not blink: return 0
	return signi(t.to-t.lane)*(-1 if returning else 1)*int(signf(t.v))

func update_traffic(dz):
	for t in traffic:
		t.old_d=t.d
		t.old_x=t.x
		# Same-direction cars leave a gap behind slow or stationary players.
		var velocity = t.v
		if t.v>0 and t.d<0 and t.d> -25 and absf(t.x-x)<2.15:
			velocity = minf(velocity,maxf(0,speed/3.6+(-t.d-8)*0.6))
		for ahead in traffic:
			if is_same(ahead,t) or signf(ahead.v)!=signf(t.v): continue
			var lead=(ahead.d-t.d)*signf(t.v)
			if lead<=0 or lead>64: continue
			# Stagger BOTH lanes. Keep space for a boosted player to
			# change lanes, even behind a slower or stopped lead vehicle.
			var gap=39.0 if t.v>0 else 26.0
			if route in [1,2,4] and sin((distance+t.d)/48.0)>0.48: gap+=10
			var pace=absf(ahead.get("velocity",ahead.v))
			velocity=signf(t.v)*minf(absf(velocity),maxf(0,pace+(lead-gap)*0.85))
		t.velocity=velocity
		t.d += velocity*DT-dz
		if (t.d>242 and velocity>speed/3.6) or t.d < -159 and (t.v<0 or speed>t.v*3.6):
			recycle(t)
			continue
		if level>0 and opts.weave and elapsed>=weave_at and t.d>70 and t.d<151 and open_lane(t):
			t.turn = 300
			t.to = t.lane ^ 1
			t.back = level>1
			weave_at = elapsed+[0,24,45,30,20][level]*HZ
		if t.turn:
			t.turn -= 1
			if t.turn >= 240 and not open_lane(t):
				t.turn = 0
				t.to = t.lane
			if t.turn>0 and t.turn<240:
				var a = smoothstep(0,90,240-t.turn)
				if t.back: a -= smoothstep(0,90,90-t.turn)
				t.x = lerpf(LANES[t.lane],LANES[t.to],a)
				if not t.turn and not t.back: t.lane = t.to
				if not t.back and t.turn==150:
					t.lane=t.to
					t.turn=0
	resolve_contacts(dz)

func resolve_contacts(dz):
	var best=2.0
	var forward=Spec.heading(distance,route).rotated(-direction*Spec.STEER_YAW)
	var passes=[]
	for t in traffic:
		var id=int(t.get("model",0))
		var span=Spec.LENGTH[model]+Spec.LENGTH[id]
		if minf(t.d,t.old_d)<=span+1.5 and maxf(t.d,t.old_d)>=-span-1.5:
			var old=Vector2(t.old_x-prev_x+Spec.curve(prev_distance+t.old_d,route)-Spec.curve(prev_distance,route),t.old_d)
			var now=Vector2(t.x-x+Spec.curve(distance+t.d,route)-Spec.curve(distance,route),t.d)
			var axis=Spec.heading(distance+t.d,route)
			var impact=Spec.sweep(old,now,forward,axis,model,id)
			if impact>=0:
				t.pass=true
				if shield:
					# Protection stays non-damaging without letting the camera enter a car.
					recycle(t)
					continue
				best=minf(best,impact)
			if absf(now.dot(axis))<=span:
				var gap=absf(now.dot(axis.orthogonal()))-Spec.WIDTH[model]-Spec.WIDTH[id]
				t.gap=minf(t.gap,gap)
				if shield or speed<=0: t.pass=true
		if t.d< -span-1.5 and not t.pass:
			if t.gap>=0 and t.gap<=0.75 and speed>0 and not shield:
				passes.append(t)
			t.pass=true
	if best<=1.0:
		# Freeze all vehicles at first contact, even at a high relative speed.
		var fraction=maxf(0.0,best-0.001)
		distance=lerpf(prev_distance,distance,fraction)
		x=lerpf(prev_x,x,fraction)
		if dz>0:
			var unused=dz*(1.0-fraction)
			path-=unused
			if stats.clean==clean: stats.clean-=unused
			if stats.split==elapsed and distance<500: stats.split=0
		for t in traffic:
			t.d=lerpf(t.old_d,t.d,fraction)
			t.x=lerpf(t.old_x,t.x,fraction)
		crash()
		return
	for passed in passes:
		stats.passes+=1
		events.append("pass")

func protection_strength():
	if shield<=0: return 0.0
	if opts.reduced: return .55
	# Four fixed ticks per blink. Only the paint highlight uses this phase.
	return .5+.5*cos(TAU*15.0*shield/HZ)

func progress_m():
	return path if roam else clampf(distance,0.0,finish_m)

func score():
	return floori(path)+50*stats.passes+(tour.found.size()*100+1000*tour.gates if tour else 0)

func result():
	var r = stats.duplicate()
	if roam: r.score=score()
	r.time = elapsed if not roam else 0
	r.metres = progress_m()
	r.average = r.metres*216.0/maxi(1,active if roam else elapsed)
	return r
