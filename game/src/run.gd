extends RefCounted
# The simulation uses fixed 60 Hz ticks. Rendering, menus and audio never advance it.
const Tour=preload("tour.gd")
var tour
const Pickups=preload("pickups.gd")
var pickups
const Handling=preload("handling.gd")
var chassis
const Spec=preload("vehicle_spec.gd")
var model=0
var random_drive=false
# The field owns collision order, the shared clock and timing planes.
var entrant=-1
var forming=false
var race_result={}
var safe_cap=INF
var line_drag=0.
var auto_braking=false
var clean_pass=false
var moved_lane=false
var goal_start=-1
var goal_items=0
var goal_won=false
var goal_ended=false
var goal_hidden=false
var goal_wins=0

func start_goal():
	goal_start=elapsed
	goal_items=pickups.count
	goal_ended=false
	goal_won=false
	goal_hidden=false

func update_goal():
	if goal_hidden or goal_ended: return
	if goal_start<0:
		if speed>0: start_goal()
		return
	if pickups.count-goal_items>=5:
		goal_won=true
		goal_ended=true
		goal_wins+=1
	elif elapsed-goal_start>=60*HZ:
		goal_ended=true

func pass_hint():
	if clean_pass or tour or entrant>=0 or level>1 or speed<=0: return ""
	var lane=0 if x< -3.5 else 1
	if x>0: return ""
	var possible=false
	for t in traffic:
		if t.v<0: continue
		if t.turn and absf(t.d)<95.: return ""
		if t.lane==lane and t.d>8. and t.d<85. and speed>t.v*3.6: possible=true
		if t.lane==(1-lane) and t.d> -40. and t.d<95.: return ""
	if possible: return "Pass left  •  A / ←" if lane else "Pass right  •  D / →"
	return ""

# Optional skill medals are independent of the participation stamp.
static func item_target(metres):
	return ceili(metres/200.)

static func target_ticks(tier,metres):
	return roundi((metres*3.6/CAPS[tier]+3.)*HZ)

func medals():
	var bits=0
	if clean_pass: bits|=1
	if pickups.count>=item_target(finish_m): bits|=2
	if elapsed<=target_ticks(level,finish_m) and moved_lane: bits|=4
	return bits


func line_index():
	return maxi(2,floori((distance+45.)/Pickups.SPACING))

func line_lane():
	return pickups.exit_lane(route,line_index())

# All four cars pay the same cornering cost away from the marked exit.
# Ramp through each bend and leave a transition before the next chain.
func line_factor():
	if not line_drag or distance<200. or finish_m-nose()<18.: return 1.
	var cell=floori(distance/Pickups.SPACING)
	var lateral=absf(x-LANES[pickups.exit_lane(route,cell)])
	# Missing the marked exit costs the same in every other lane.
	# A driver on the outside must not pay extra for a second lane.
	var wide=smoothstep(1.35,3.35,lateral)
	var phase=fposmod(distance,100.)
	return 1.-line_drag*wide*smoothstep(0.,40.,phase)*(1.-smoothstep(78.,100.,phase))

var gates=0
var finish_us=-1

func nose():
	return distance+Spec.LENGTH[model]

func ring_pose():
	tour.before=tour.pos
	tour.old_yaw=tour.yaw
	tour.yaw=distance/Tour.R
	tour.pos=Tour.radial(tour.yaw)*(Tour.R+x)
	tour.region=Tour.zone(tour.pos)

var prev_distance=0.0
var prev_x=-5.25
const HZ = 60
const DT = 1.0 / HZ
const SHIELD_TICKS = 5 * HZ
const LENGTHS = [1000,2000,3000,5000] # metres along the road
const DEFAULT_LENGTH = 2000
const BOOST_RISE = 1.5
const BOOST_FALL = 1.2
const TRAFFIC_KMH = [49,63,77,91,105]
const CAPS = [90,120,150,180,210]
const RANDOM_SPEEDS = [CAPS[0],CAPS[1],CAPS[2]]
const BOOST_KMH = 60.0
const ACCEL_KMH_S = [24,26,28,30,32]
const FULL_SPEED = 300 # Dial range and unrestricted setting, above the 270 km/h peak.
const LIMITS=[35,45,55,65,75,90,105,120,FULL_SPEED]
const CRUISE = [35,42,56,63,77]
const LANES = [-5.25,-1.75,1.75,5.25]
const VIEWS = ["Chase","Cockpit","Bonnet","Bumper","Far Chase"]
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
var health=100
var damage_tick=-100
var damage_amount=0
var scrape_tick=-100
var scrape_point=Vector3.ZERO
var scrape_speed=0.
var friction_tick=-100
var rub_start=0
var rub_entry=0.
const SPARK_TICKS=25
var edge_contact={}
const RUB_TICKS=27
var hidden = false
var finished = false
var boost_ramp=0.0
var boost_power=0.0
var base = 0.0
var speed = 0.0
# One transmission for engine sound, shift cues and both instrument clusters.
# Fractions of the normal speed cap. Nitrox extends sixth gear.
const UPSHIFT=[.16,.32,.48,.64,.80]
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
var clean_before_tick=0.0
var steer = 0.0
var events = []

func _init(settings: Dictionary, tier:int, place:int, endless:bool, clock:int, seed_value:int,car_model:int=0,driver:int=-1):
	entrant=driver
	model=car_model
	chassis=Handling.new(model)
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
	for i in range(2+level if entrant<0 else 0):
		var lane = [2,1,3,0][i%4]
		var d = [115.0,64.0,149.0,102.0,-66.0,-112.0][i]
		traffic.append({"model":(i+1)%5,"d":d,"x":LANES[lane],"lane":lane,"v":0.0,"pass":false,"turn":0,"to":lane,"back":false,"gap":100.0})
		set_speed(traffic[-1])
		assign_plate(traffic[-1])

	if route==5: tour=Tour.new(self)
	pickups=Pickups.new(seed_value)
	pickups.racing=entrant>=0
	pickups.refresh(self)

func assign_plate(t):
	var number=plate_rng.randi_range(100000,999999)
	while traffic.any(func(other): return other.get("number")==number):
		number=plate_rng.randi_range(100000,999999)
	t.number=number
	t.city=CITIES[plate_rng.randi_range(0,CITIES.size()-1)]

func set_speed(t):
	var v = TRAFFIC_KMH[level] / 3.6
	if level<2 and t.lane<2 and route!=5:
		t.v=CAPS[level]/3.6*rng.randf_range(.61,.77)
	else:
		t.v = v * (rng.randf_range(0.55,0.90) if t.lane<2 else -rng.randf_range(0.54,0.88))

# A contact episode counts once towards Fewest bumps. Prolonged rubbing
# wears the paint on a fixed clock, independent of render rate and camera.
func damage(amount,source,kind):
	if shield or recovery or finished: return
	var cooldown=50 if kind=="bump" else 10
	var first=elapsed-source.get("touched",-100)>cooldown or source.get("kind","")!=kind
	source.touched=elapsed
	source.kind=kind
	if not first and (kind!="scrape" or elapsed<source.due): return
	source.due=elapsed+RUB_TICKS
	if first: stats.hits+=1
	clean=0.
	damage_tick=elapsed
	damage_amount=mini(health,amount)
	health-=damage_amount
	if health>0:
		events.append(kind)
		return
	recovery=240
	hidden=false
	locked=true
	freeze_vehicle()
	events.append("hit")

func crash():
	damage(100,{},"hit")

func spark_contact(side,depth,slip):
	scrape_point=Vector3(side*(Spec.WIDTH[model]+.04),.48,depth)
	scrape_speed=maxf(slip,absf(speed)/3.6*.32)
	scrape_tick=elapsed

func rub(side,depth,slip,wear,source):
	if shield or recovery or finished: return
	spark_contact(side,depth,slip)
	# A brush takes 1.5% off once. Continuing to rub eases down to 7%
	# below entry speed over half a second, even under throttle. No repeated
	# multiplication, boost cancellation or double drag when pinned.
	if friction_tick!=elapsed:
		if elapsed-friction_tick>3:
			rub_start=elapsed
			rub_entry=absf(speed)
		friction_tick=elapsed
		var drag=lerpf(.015,.07,smoothstep(0.,.5,(elapsed-rub_start)*DT))
		var ceiling=rub_entry*(1.-drag)
		# Allow a crawling or stationary car to drive out of a scrape.
		if elapsed>rub_start: ceiling=maxf(ceiling,12.)
		if absf(speed)>ceiling:
			base*=ceiling/absf(speed)
			speed=signf(speed)*ceiling
	if wear>0:
		damage(wear,source,"scrape")
		if damage_tick==elapsed: chassis.dent(side,depth,damage_amount)

func brush_edge(side,wear_threshold=22.):
	var kmh=absf(speed)
	if kmh>.5 and not shield and not recovery:
		if elapsed-edge_contact.get("edge_tick",-100)>5:
			var normal=absf(chassis.lateral)
			if tour: normal=maxf(normal,kmh/3.6*.18)
			chassis.impulse(-side*minf(2.2,normal*.34),Spec.LENGTH[model]*.6,0.,0.)
			if not tour: x=side*(7.25-absf(chassis.kick)*DT)
		edge_contact.edge_tick=elapsed
		rub(side,-Spec.LENGTH[model]*.36,kmh/3.6,5 if kmh>wear_threshold else 0,edge_contact)

# Resolve the approaching component along a contact normal. A soft restitution
# and bounded recoil keep nudges controllable. Tangential speed survives.
func exchange(t,along,lateral,normal,closing,forward,axis,right,graze):
	if closing<=0. or shield or recovery: return
	var other_mass=Handling.MASS[t.get("model",0)]
	var impulse=1.12*closing/(1./chassis.mass+1./other_mass)
	var dv=-normal*(impulse/chassis.mass)
	var reaction=normal*(impulse/other_mass)
	var flank=dv.dot(right)
	var longitudinal=dv.dot(forward)
	chassis.impulse(flank,clampf(along,-Spec.LENGTH[model],Spec.LENGTH[model]),lateral*.5,longitudinal)
	t.push=clampf(t.get("push",0.)+reaction.dot(right),-2.8,2.8)
	t.surge=clampf(t.get("surge",0.)+reaction.dot(axis),-12.,12.)
	t.twist=clampf(-t.push*.041+signf(lateral)*t.surge*.006,-.135,.135)
	if not graze:
		slow_to(maxf(0.,absf(speed)+signf(speed)*longitudinal*3.6))

# Return traffic to its planned course gently after the initial recoil.
func settle(t):
	if not t.has("surge"): return
	t.surge=move_toward(t.surge,0.,DT*6.)
	t.drift=clampf(t.get("drift",0.)+t.push*DT,-.68,.68)
	t.push+=(-t.drift*13.-t.push*5.)*DT
	t.twist=move_toward(t.twist,0.,DT*.29)
	if absf(t.drift)+absf(t.push)<.001 and not t.surge and not t.twist:
		clear_response(t)

func clear_response(t):
	for key in ["push","drift","twist","surge"]: t.erase(key)

func is_graze(delta,forward,axis,id):
	var line=(forward+axis*signf(forward.dot(axis))).normalized()
	var ratio=absf(delta.cross(line))/(Spec.WIDTH[model]+Spec.WIDTH[id])
	var side=absf(delta.dot(line))<(Spec.LENGTH[model]+Spec.LENGTH[id])*.68 and ratio>.45
	return side or (ratio>.71 and absf(forward.dot(axis))>.72)

# Classify the first swept pose, before either car can cross the other.
# The road axes point down the road regardless of which way traffic drives.
func touch_car(t,delta,forward,axis,right):
	var id=int(t.get("model",0))
	var other=axis*(-1. if t.v<0 else 1.)
	var facing=forward.dot(other)
	var line=(forward+axis*signf(forward.dot(axis))).normalized()
	var across=Vector2(line.y,-line.x)*signf(right.dot(Vector2(forward.y,-forward.x)))
	var lateral=delta.dot(across)
	var along=delta.dot(line)
	# Use the actual closing velocity, including a rival changing lanes.
	# Do not count an overlapping bumper moving away as a second impact.
	var across_speed=chassis.kick if tour else chassis.lateral
	var rival_side=t.get("push",0.)
	if not tour and t.has("old_x"): rival_side=(t.x-t.old_x)*HZ
	var travel=forward if tour else forward.rotated(direction*Spec.STEER_YAW+chassis.yaw)
	var relative=travel*speed/3.6-axis*t.get("velocity",t.v)+right*(across_speed-rival_side)
	var slip=relative.length()
	if is_graze(delta,forward,axis,id):
		if slip>.15 or absf(direction)>.05:
			var depth=-clampf(along*.58,-Spec.LENGTH[model]*.89,Spec.LENGTH[model]*.89)
			var side=right*signf(lateral)
			exchange(t,along,lateral,side,relative.dot(side),forward,axis,right,true)
			rub(signf(lateral),depth,slip,3+mini(4,int(slip/16.)),t)
		return true
	var width=Spec.WIDTH[model]+Spec.WIDTH[id]
	var normal=(forward*signf(along)+right*clampf(lateral/width,-.68,.68)).normalized()
	var closing=relative.dot(normal)
	if closing<=.15: return false
	if not shield and not recovery and closing>2.:
		spark_contact(signf(lateral) if absf(lateral)>.2 else 0.,-signf(along)*Spec.LENGTH[model],closing)
	exchange(t,along,lateral,normal,closing,forward,axis,right,false)
	if facing<-.65 and along>0.:
		damage(100,t,"hit")
	else:
		# Received change in velocity depends on the other car's share
		# of total mass. Cap the effect to keep small cars forgiving.
		var mass_share=clampf(2.*Handling.MASS[id]/(chassis.mass+Handling.MASS[id]),.78,1.22)
		damage(clampi(roundi(7.+closing*1.35*mass_share),8,80),t,"bump")
	if damage_tick==elapsed: chassis.dent(clampf(lateral*.5,-.5,.5),-signf(along)*Spec.LENGTH[model],damage_amount)
	return false

# Reverse credit for the unused part of a tick, including at the finish line.
func trim_travel(unused):
	distance-=unused
	if unused<=0.: return
	path-=unused
	if stats.clean>clean_before_tick: stats.clean=maxf(clean_before_tick,stats.clean-unused)
	clean=maxf(0.,clean-unused)
	if stats.split==elapsed and distance<500: stats.split=0

func slow_to(kmh):
	base=signf(base)*minf(absf(base),kmh)
	speed=base
	boost_ramp=0.
	boost_power=0.
	boost=false

func gear_label():
	return "R" if gear<0 else ("N" if gear==0 else str(gear))

func speed_cap():
	return minf(CAPS[level],opts.limit)

func transmission():
	var previous=gear
	var v=absf(speed)
	var cap=speed_cap()
	if shift_ticks>0: shift_ticks-=1
	if stripe_ticks>0: stripe_ticks-=1
	if v<.1: gear=0
	elif speed<0: gear=-1
	else:
		gear=maxi(1,gear)
		while gear<6 and v>=cap*UPSHIFT[gear-1]: gear+=1
		# Keep the downshift gap smaller than a gear even at the 35 km/h limit.
		var gap=minf(4.,cap*.04)
		while gear>1 and v<cap*UPSHIFT[gear-2]-gap: gear-=1
	if gear!=previous and gear!=0:
		events.append("engage" if previous<=0 or gear<0 else ("upshift" if gear>previous else "downshift"))
		shift_ticks=10
	var target=850.
	if gear==6:
		# 3000 RPM at 90 km/h, 3900 at 210. Boost keeps the same ratio.
		var cruise_rpm=3000.+7.5*(cap-CAPS[0])
		target+=(cruise_rpm-target)*v/cap
	elif gear>0:
		target+=4150.*v/(cap*UPSHIFT[gear-1])
	elif gear<0: target+=v*240.
	rpm=lerpf(rpm,target,.29)

func stripe(old_offset,offset):
	if stripe_ticks or absf(speed)<6 or not direction: return
	if floori(old_offset/3.5)!=floori(offset/3.5):
		events.append("lane")
		stripe_ticks=13

func freeze_vehicle():
	chassis.stop()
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

# Limit approach speed using the actual bumper gap and available grip.
# Reserve the remaining boost coast and leave room even for long vehicles.
func following_speed(t,ahead,pace,desired):
	# Leave a time gap to absorb a second slowdown in a queue. A negative
	# margin must slow below the lead car until the buffer is restored.
	var room=ahead-Spec.LENGTH[model]-Spec.LENGTH[t.get("model",0)]-5.-.32*pace
	var closing=maxf(0.,speed/3.6-pace)
	var decel=maxf(4.,48./3.6*chassis.grip+chassis.grade*9.81)
	var reserve=closing*.25+maxf(0.,speed-base)/3.6*BOOST_FALL*.5
	var usable=maxf(0.,room-reserve)
	var approach=minf(sqrt(2.*decel*usable),room*.65)
	return minf(desired,maxf(0.,pace+approach)*3.6)

func step(forward:bool, backward:bool, turn:float, brake:bool, shift:bool):
	if finished: return
	prev_x=x
	prev_distance=distance
	if start:
		start -= 1
		if start%60 == 0: events.append("go" if not start else "tick")
		return
	elapsed += 1
	if roam and not tour: update_goal()
	if recovery:
		if recovery==180: events.append("repair")
		recovery -= 1
		if recovery == 120:
			health=100
			chassis.repair()
			edge_contact.clear()
			x = last_safe
			prev_x = x
			if tour and entrant<0: tour.restore(self)
			chassis.sample(self)
			for t in (traffic if entrant<0 else []):
				if not tour and absf(t.d)<maxf(48.,absf(t.v)*3.+8.):
					recycle(t)
		if recovery<=120 and recovery%60==0:
			events.append("go" if not recovery else "tick")
		if not recovery:
			shield = SHIELD_TICKS
			cruising = opts.cruise
		return
	world = (world+1)%36000
	if opts.auto_lights and world in [2700,20700]: lamps = world==20700
	var cap = speed_cap()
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
	if entrant>=0:
		if desired>0 and safe_cap<minf(opts.limit,boosted_speed(desired,1. if shift else boost_power)):
			safe=true
			desired=minf(desired,safe_cap)
	elif (level<2 or (cruising and not forward) or opts.assist or opts.get("slow",false)) and desired>0:
		for t in (tour.vehicles if tour else traffic):
			if t.v<=0: continue
			var pace=maxf(0.,t.get("velocity",t.v))
			var ahead
			if tour:
				if absf(angle_difference(tour.yaw,Tour.angle(tour.pos)))>=.38: continue
				if absf(tour.pos.length()-t.pos.length())>=2.45: continue
				ahead=(t.pos-tour.pos).dot(Tour.facing(tour.yaw))
			else:
				ahead=t.d
				if not approaching_lane(t): continue
			if ahead<=0: continue
			var ceiling=desired
			if forward and (shift or boost_power>0.):
				ceiling=minf(opts.limit,boosted_speed(desired,1. if shift and not locked else boost_power))
			var limit=following_speed(t,ahead,pace,ceiling)
			if limit<ceiling:
				desired=minf(desired,limit)
				safe=true
	auto_braking=safe
	if entrant>=0 and desired>0:
		desired=minf(desired,CAPS[level]*line_factor())
	if base*desired<0: desired = 0
	if safe and desired<base: braking=true
	previous_base=base
	base = chassis.drive(self,desired,safe,brake)
	if not shift or not forward: locked = false
	elif brake or backward or previous_base<0: locked = true
	# Auto slow suppresses Nitrox only while traffic limits acceleration.
	boost = forward and shift and not locked and not safe and 0<base and base<opts.limit and fuel>0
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
	var tick_fraction=1.
	if entrant<0 and not roam and dz>0. and distance+dz>=finish_m:
		# Stop both cars at the line. A crossing after this instant cannot
		# retroactively cause damage during the unused portion of the tick.
		tick_fraction=(finish_m-distance)/dz
		dz=finish_m-distance
	clean_before_tick=stats.clean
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
	direction = chassis.steer(self,turn)
	if tour and entrant<0:
		var old_radius=tour.pos.length()
		tour.drive(self,dz,turn)
		pickups.advance(self)
		var ring=Tour.lane(tour.pos)
		if not tour.crossing and absf(old_radius-ring)<7 and absf(tour.pos.length()-ring)<7:
			stripe(old_radius-ring,tour.pos.length()-ring)
		if shield: shield-=1
		return
	var dx = chassis.lateral*DT*tick_fraction
	if absf(x)<0.45: dx *= 0.65
	x += dx
	if turn and x> -3.5: moved_lane=true
	stripe(prev_x,x)
	if not forming and not turn and absf(speed)>1 and opts.assist:
		var nearest = LANES[clampi(floori((x+7)/3.5),0,3)]
		x = move_toward(x,nearest,DT*1.3*tick_fraction)
	if absf(x)>7.25:
		brush_edge(signf(x))
	x = clampf(x,-7.25,7.25)
	if entrant>=0:
		distance=maxf(-30.,distance)
		return
	update_traffic(dz,tick_fraction)
	pickups.advance(self)
	# Resolve swept contacts before awarding a finish on the same tick.
	if not roam and not recovery and distance>=finish_m:
		finished=true
		events.append("finish")
	if not recovery and x<0 and absf(x)<6.1:
		last_safe = LANES[0 if x< -3.5 else 1]
	if shield: shield -= 1

func recycle(t):
	clear_response(t)
	assign_plate(t)
	var lane = rng.randi_range(0,3)
	var d = rng.randf_range(171,187)
	if Handling.ELEVATION[route]>1. and sin((distance+d)/48.0)>0.48: d+=42
	if lane<2 and speed<12: d = -d
	# Reserve the player's lane-change distance even when traffic is
	# recycled during a full-speed run or a crowded respawn.
	var spacing=traffic_spacing(lane<2)
	for attempt in traffic.size()+1:
		var blocked=false
		for other in traffic:
			if is_same(other,t) or (other.lane<2)!=(lane<2): continue
			if absf(other.d-d)<spacing: blocked=true
		if not blocked: break
		d+=signf(d)*(spacing+1.)
	t.d = d
	t.old_d=d
	t.old_x=LANES[lane]
	t.lane = lane
	t.x = LANES[lane]
	t.turn = 0
	t.to = lane
	t.pass = false
	t.erase("touched")
	t.gap = 100
	set_speed(t)
	t.velocity=t.v

func boosted_speed(normal,power):
	return normal+BOOST_KMH*power*maxf(0.0,normal)/CAPS[level]

# A signalling vehicle already reserves its destination for assisted braking.
func approaching_lane(t,offset=0.):
	var margin=Spec.WIDTH[model]+Spec.WIDTH[t.get("model",0)]+.34
	if absf(t.x-x-offset)<margin: return true
	if not t.turn: return false
	var destination=LANES[t.lane if t.back and t.turn<=150 else t.to]
	return x+offset>=minf(t.x,destination)-margin and x+offset<=maxf(t.x,destination)+margin

# Anticipate the first unprotected second, including a move across the road.
# Keep unrelated traffic in place so the road does not empty on respawn.
func exit_gain():
	# One second of acceleration plus the fastest part of the Nitrox ramp.
	# Bound the extra travel by the remaining headroom under both caps.
	if not throttle: return 0.
	var cap=minf(opts.limit,CAPS[level]+BOOST_KMH)
	var extra=ACCEL_KMH_S[level]*(1.+BOOST_KMH/CAPS[level])
	if boost: extra+=BOOST_KMH*1.5/BOOST_RISE
	return minf(maxf(0.,cap-speed)/3.6,extra/7.2)

func shield_conflict(t):
	if not shield or shield>HZ: return false
	var closing=speed/3.6-t.velocity
	var buffer=Spec.LENGTH[model]+Spec.LENGTH[t.get("model",0)]+1.
	# A driver may still be accelerating and steering as protection ends.
	var gain=exit_gain()
	if t.d>buffer+maxf(0.,closing+gain) or t.d< -buffer+minf(0.,closing): return false
	if approaching_lane(t): return true
	# Sweep to the far edge of the possible encounter. Testing just the
	# endpoint can miss a car between our current and projected positions.
	var horizon=clampf((absf(t.d)+buffer)/maxf(1.,absf(closing)),0.,1.)
	var shift=clampf(chassis.lateral*horizon,-3.5,3.5)
	return approaching_lane(t,shift) or approaching_lane(t,shift*.5)

func traffic_spacing(forward):
	# Include bumper lengths and time to clear one lane at current speed.
	var pace=maxf(0.,speed/3.6)
	if not forward: pace+=TRAFFIC_KMH[level]/3.6
	# Allow one second at full closing speed plus both bumper lengths.
	# Hold a reserve while accelerating so a boost cannot outrun the gap.
	if throttle: pace+=exit_gain()
	return maxf(40.,pace+7.)

func room_to_change(t,preview):
	# Bound average speed over the warning interval, assuming full throttle
	# and full boost. A slow car cannot reach its peak instantaneously.
	var mean_base=minf(CAPS[level],maxf(0.,base)+ACCEL_KMH_S[level]*preview*.5)
	var closing=maxf(0.0,minf(boosted_speed(mean_base,1.0),opts.limit)/3.6-minf(t.v,t.get("velocity",t.v)))
	var buffer=Spec.LENGTH[model]+Spec.LENGTH[int(t.get("model",0))]+2.
	return t.d>maxf(38.,closing*preview+buffer)

func open_lane(t,preview=0.):
	if shield or not room_to_change(t,preview if preview>0 else PREVIEW[level]): return false
	# Extra sight distance at the tops of hills on the climbing routes.
	if Handling.ELEVATION[route]>1.:
		# The crest can fall between two clear endpoints of the sight line.
		var crest=fposmod(PI*.5-distance/48.,TAU)*48.
		if crest<=t.d+10. or sin(distance/48.)>.65: return false
	for other in traffic:
		if is_same(other,t): continue
		if other.turn: return false
		if (other.lane<2)!=(t.lane<2): continue
		var initial=other.d-t.d
		var horizon=preview if preview>0 else 5.0
		var final=initial+(other.get("velocity",other.v)-t.get("velocity",t.v))*horizon
		# Reserve both lanes through the entire move, even for a long
		# vehicle. A gap at the signal alone is insufficient.
		if initial*final<=0 or minf(absf(initial),absf(final))<traffic_spacing(t.lane<2): return false
	return true

func indicator(t):
	if not t.turn: return 0
	var returning=t.back and t.turn<150
	var blink=t.turn%30>=15
	if not blink: return 0
	return signi(t.to-t.lane)*(-1 if returning else 1)*int(signf(t.v))

func update_traffic(dz,tick_fraction=1.):
	for t in traffic:
		t.old_d=t.d
		t.old_x=t.x
		# Same-direction cars leave a gap behind slow or stationary players.
		var drift=t.get("drift",0.)
		settle(t)
		var velocity = t.v+t.get("surge",0.)
		if t.v>0 and t.d<0 and t.d> -55 and approaching_lane(t):
			var gap=Spec.LENGTH[model]+Spec.LENGTH[t.get("model",0)]+3.5
			velocity=minf(velocity,maxf(0.,speed/3.6+(-t.d-gap)*.65))
		for ahead in traffic:
			if is_same(ahead,t) or signf(ahead.v)!=signf(t.v): continue
			var lead=(ahead.d-t.d)*signf(t.v)
			if lead<=0 or lead>110: continue
			# Stagger BOTH lanes. Keep space for a boosted player to
			# change lanes, even behind a slower or stopped lead vehicle.
			# At 270 km/h allow a full lane change plus steering response.
			var gap=traffic_spacing(t.v>0)
			if Handling.ELEVATION[route]>1.: gap+=10.*smoothstep(.06,.8,sin((distance+t.d)/48.))
			var pace=absf(ahead.get("velocity",ahead.v))
			velocity=signf(t.v)*minf(absf(velocity),maxf(0,pace+(lead-gap)*0.85))
		t.velocity=velocity
		t.d += velocity*DT*tick_fraction-dz
		if (t.d>242 and velocity>speed/3.6) or t.d < -159 and (t.v<0 or speed>t.v*3.6):
			recycle(t)
			continue
		if level>0 and opts.weave and elapsed>=weave_at and t.d>70 and t.d<151 and open_lane(t):
			t.turn = 300
			t.to = t.lane ^ 1
			t.back = level>1
			weave_at = elapsed+[0,24,45,30,20][level]*HZ
		var planned=t.x-drift
		if t.turn:
			t.turn -= 1
			if t.turn >= 240 and not open_lane(t):
				t.turn = 0
				t.to = t.lane
			if t.turn>0 and t.turn<240:
				var a = smoothstep(0,90,240-t.turn)
				if t.back: a -= smoothstep(0,90,90-t.turn)
				planned = lerpf(LANES[t.lane],LANES[t.to],a)
				# Never start the return swing across an approaching car.
				# If the player caught up, stay in the new lane instead.
				if t.back and t.turn>=90 and t.turn<=150 and not open_lane(t,t.turn*DT+.5):
					t.back=false
				if not t.back and t.turn<=150:
					t.lane=t.to
					t.turn=0
		t.x=clampf(planned+t.get("drift",0.),-7.25,7.25)
	resolve_contacts(dz)

func resolve_contacts(dz):
	var best=2.0
	var best_graze=false
	var target
	var offset
	var other_axis
	var forward=Spec.heading(distance,route).rotated(-direction*Spec.STEER_YAW-chassis.yaw)
	var passes=[]
	var overtook=false
	for t in traffic:
		var id=int(t.get("model",0))
		var span=Spec.LENGTH[model]+Spec.LENGTH[id]
		if shield_conflict(t):
			recycle(t)
			continue
		if minf(t.d,t.old_d)<=span+1.5 and maxf(t.d,t.old_d)>=-span-1.5:
			var old=Vector2(t.old_x-prev_x+Spec.curve(prev_distance+t.old_d,route)-Spec.curve(prev_distance,route),t.old_d)
			var now=Vector2(t.x-x+Spec.curve(distance+t.d,route)-Spec.curve(distance,route),t.d)
			var axis=Spec.heading(distance+t.d,route).rotated(-t.get("twist",0.))
			var impact=Spec.sweep(old,now,forward,axis,model,id)
			if not roam and distance>=finish_m and impact>=1.-.00001:
				# A genuine tie goes to the driver.
				continue
			if impact>=0:
				t.pass=true
				if shield:
					# Protection stays non-damaging without letting the camera enter a car.
					recycle(t)
					continue
				# An ongoing scrape must not mask a frontal collision in
				# the same tick, regardless of traffic list order.
				var contact=old.lerp(now,impact)
				var graze=is_graze(contact,forward,axis,id)
				# Rounding and a rotating corner can leave a slight overlap
				# from the previous tick. Let a separating bumper escape.
				if impact==0. and not graze and old.dot(forward)*(now-old).dot(forward)>0.:
					continue
				if (best_graze and not graze) or (impact<best and (not graze or best_graze or best>1.)):
					best_graze=graze
					best=impact
					target=t
					offset=contact
					other_axis=axis
			if absf(now.dot(axis))<=span:
				var gap=absf(now.dot(axis.orthogonal()))-Spec.WIDTH[model]-Spec.WIDTH[id]
				t.gap=minf(t.gap,gap)
				if shield or speed<=0: t.pass=true
		if t.d< -span-1.5 and not t.pass:
			if moved_lane and t.v>0 and speed>t.v*3.6 and t.gap<5. and t.gap>0. and not shield and clean>35. and x<0:
				overtook=true
			if t.gap>=0 and t.gap<=0.75 and speed>0 and not shield:
				passes.append(t)
			t.pass=true
	if best<=1.0 and not recovery:
		var right=Vector2(other_axis.y,-other_axis.x)
		var id=int(target.get("model",0))
		var scrape=touch_car(target,offset,forward,other_axis,right)
		if scrape and not recovery:
			# Constrain the side in the rival's frame. Keep longitudinal
			# momentum and let the driver steer away from the contact.
			var clearance=Spec.side_span(forward,other_axis,model,id)
			var sep=Vector2(target.x-x+Spec.curve(distance+target.d,route)-Spec.curve(distance,route),target.d)
			var sign_side=signf(offset.dot(right))
			var push=maxf(0.,clearance-sign_side*sep.dot(right))/right.x
			var goal=x-sign_side*push
			# When pinned, share separation with the rival instead of
			# pushing the driver through a second car on the opposite side.
			var bound=-sign_side*7.25
			for other in traffic:
				if is_same(other,target) or (other.x-x)*sign_side>=0.: continue
				var oid=int(other.get("model",0))
				if absf(other.d)>Spec.LENGTH[model]+Spec.LENGTH[oid]+.5: continue
				var axis=Spec.heading(distance+other.d,route).rotated(-other.get("twist",0.))
				var separation=Vector2(other.x-x+Spec.curve(distance+other.d,route)-Spec.curve(distance,route),other.d)
				var free=-sign_side*separation.dot(Vector2(axis.y,-axis.x))-Spec.side_span(forward,axis,model,oid)
				var limit=x-sign_side*maxf(0.,free)/axis.y
				bound=maxf(bound,limit) if sign_side>0 else minf(bound,limit)
			x=maxf(goal,bound) if sign_side>0 else minf(goal,bound)
			var recoil=x-goal
			target.x+=recoil
			if recoil:
				target.drift=target.get("drift",0.)+recoil
				target.merge({"push":0.,"surge":0.,"twist":0.})
			return
		# Stop at the contact point even when the total approach is more
		# than a metre per tick. Only a wreck freezes the simulation.
		var fraction=maxf(0.0,best-0.001)
		x=lerpf(prev_x,x,fraction)
		trim_travel(dz*(1.-fraction))
		for t in traffic:
			t.d=lerpf(t.old_d,t.d,fraction)
			t.x=lerpf(t.old_x,t.x,fraction)
		if not recovery:
			var sign_depth=1. if offset.dot(forward)>=0 else -1.
			target.d=sign_depth*maxf(absf(target.d)+.10,Spec.LENGTH[model]+Spec.LENGTH[id]+.04)
		return
	if overtook and not clean_pass:
		clean_pass=true
		events.append("stamp")
	for passed in passes:
		stats.passes+=1
		events.append("pass")

# Hide the exterior for 100 ms twice a second. Start and end fully visible.
func shield_blink_off():
	if shield<=0 or opts.reduced: return false
	var phase=(SHIELD_TICKS-shield)%(HZ/2)
	return phase>=12 and phase<18

# The HUD and bonnet pulse while the exterior blinks. Reduced motion uses
# a steady highlight in every view.
func protection_strength():
	if shield<=0: return 0.
	if opts.reduced: return .35
	return .64 if shield_blink_off() else 0.

func progress_m():
	return path if roam else clampf(nose() if entrant>=0 else distance,0.0,finish_m)

func score():
	return floori(progress_m())+50*stats.passes+pickups.count*Pickups.VALUE+(tour.found.size()*100+1000*tour.gates+250*tour.passes.size() if tour else 0)

func result():
	var r = stats.duplicate()
	r.score=score()
	r.pickups=pickups.count
	if tour: r.stars=tour.found.size()
	r.time = elapsed if not roam else 0
	r.metres = progress_m()
	r.average = r.metres*216.0/maxi(1,active if roam else elapsed)
	return r
