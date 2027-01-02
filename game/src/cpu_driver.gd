extends RefCounted
# A controller has its own reaction clock and random stream. Its only outputs
# are requests for the same throttle, steering, brake and Nitrox as the player.
const Run=preload("run.gd")
const STYLES=["Patient","Passer","Sprinter","Finisher"]
const HEADWAY=[1.35,1.05,.8]
const RESERVE=[3.,2.3,1.7]
const MISSED=[.24,.13,.04]
var rng=RandomNumberGenerator.new()
var skill:int
var style:int
var launch:int
var reaction:int
var pace:float
var lane:int
var target:int
var wait=0
var opportunity=-1
var ignored=false
var sector=-1
var variance=0.
var gas=false
var brake=false
var steer=0.
var nitro=false
var clear_ticks=0
var stalled=0
var scheduled=-1
var signal_tick=-1

func _init(seed_value,level,personality,start_lane):
	rng.seed=seed_value
	skill=level
	style=personality
	lane=start_lane
	target=lane
	launch=rng.randi_range([27,15,7][skill],[48,33,18][skill])
	reaction=rng.randi_range([18,10,5][skill],[30,18,10][skill])
	pace=rng.randf_range([.890,.902,.926][skill],[.991,.989,.997][skill])

# Pace offsets in thousandths of the normal speed cap. A short sprint
# leaves less time to recover from a missed boost than a long race does.
# Within each distance: Low, Medium, High. Each row covers levels 1–5.
const PACE_TRIM={
	1000: [[-24,-64,-46,-21,  0], [-30,-73,-53,-32,-18], [-11,-70,-52,-30,-18]],
	2000: [[ -6,-15,  3, 13, -1], [ -4,-17,  1, 10, -4], [  0,-12, -2,  7, -3]],
	3000: [[ -9, -5,  6,  2,  9], [ -8, -5,  8,  2,  6], [ -3, -1,  4, -2,  2]],
	5000: [[ -5,  5, 11, 13, 15], [ -3,  9, 13, 14, 16], [  1,  7, 10, 10, 10]],
	2639: [[-10,  1, -2,  4, 13], [ -8,  2, -3,  3, 11], [ -2,  4, -1,  0,  5]],
}

# With three opponents there is one fewer chance of meeting a fast
# rival. Compensate at grid creation, especially in short sprints where
# launch delay matters most. Units are thousandths of the normal cap.
const FOUR_CAR_TRIM={
	1000: [10.,10.,3.],
	2000: [6.,6.,5.],
	2639: [6.,6.5,5.],
	3000: [5.,5.,5.],
	5000: [3.,3.5,5.5],
}

# Called once when building the field. No track-specific result selection,
# player history or live position can influence the driver's pace target.
func set_course(tier,metres):
	var distance=roundi(metres)
	if PACE_TRIM.has(distance):
		pace+=(PACE_TRIM[distance][skill][tier]+FOUR_CAR_TRIM[distance][skill])*.001
		# Account for the time drivers spend away from the marked exit.
		pace+=[-.0075,-.0205,-.041][skill]

func reset_lane(index):
	lane=index
	target=index
	wait=0
	stalled=0
	brake=false
	steer=0.
	clear_ticks=0
	signal_tick=-1
	opportunity=-1
	scheduled=-1
	ignored=false
	gas=false
	nitro=false

func safe_distance(v,u,grip,grade):
	var braking=maxf(5.,78./3.6*grip+9.81*grade)
	var reserve=v*reaction/60.+maxf(0.,v*v/(2.*braking)-maxf(0.,u)**2/48.)
	return 2.+maxf(v*(HEADWAY[skill]+(.16 if style==0 else 0.)),reserve)

# Reserve the final two seconds of a returning car’s shield so a pass
# cannot commit to a gap that closes as soon as protection ends.
# Compare projected progress over three seconds. Reservations are made from
# the common snapshot in entrant order, so two racers can't claim the same gap.
func space(field,r,index,changing):
	var x=Run.LANES[index]
	var v=maxf(0.,r.speed/3.6)
	var reach=3.*minf(r.opts.limit,Run.CAPS[r.level]+60.)/3.6
	for other in field.cars:
		if other==r or other.finished or other.recovery or other.shield>Run.HZ*2: continue
		var d=field.delta(r,other)
		var margin=Run.Spec.WIDTH[r.model]+Run.Spec.WIDTH[other.model]+.4
		var end=other.x+clampf(other.chassis.lateral,-3.5,3.5)
		if other.entrant and not other.forming:
			end=Run.LANES[field.brains[other.entrant].target]
		if x<minf(other.x,end)-margin or x>maxf(other.x,end)+margin: continue
		var gap=absf(d)-Run.Spec.LENGTH[r.model]-Run.Spec.LENGTH[other.model]
		var u=other.speed/3.6
		# Give the starting pack room to spread out before the first pass.
		if changing and (r.forming or other.forming) and gap<maxf(12.,v*.7): return -INF
		if d<0:
			# Never squeeze a faster car behind us, including one on boost.
			if changing and gap<maxf(10.+maxf(0.,u)*.48,(u-v)*3.+10.): return -INF
		else:
			if changing:
				var needed=maxf(9.+v*.48,(v-u)*3.+10.)
				if v>u: needed=maxf(needed,safe_distance(v,u,r.chassis.grip,r.chassis.grade))
				if gap<needed: return -INF
			reach=minf(reach,gap+u*3.-safe_distance(v,u,r.chassis.grip,r.chassis.grade))
	return reach

# Prefer moving one lane closer to the next chain, but only inside
# the existing collision forecast. A blocked exit never wins a reservation.
func line_value(r,index):
	if r.distance<140. or r.finish_m-r.distance<70.: return 0.
	return -abs(index-r.line_lane())*[8.,15.,24.][skill]

func plan(field,r):
	if lane!=target or absf(r.x-Run.LANES[lane])>.35: return
	if wait>0 and not brake: return
	var best=space(field,r,lane,false)+2.+line_value(r,lane)
	var choice=lane
	for candidate in [lane-1,lane+1]:
		if candidate<0 or candidate>3: continue
		var room=space(field,r,candidate,true)+line_value(r,candidate)
		if room>best:
			best=room
			choice=candidate
	if opportunity!=choice:
		opportunity=choice
		ignored=rng.randf()<MISSED[skill]*(.5 if style==1 else 1.)
		signal_tick=r.elapsed
		scheduled=r.elapsed+reaction
	# One missed opening costs time, never an indefinite queue.
	if ignored and r.elapsed>=scheduled+90:
		ignored=false
		signal_tick=r.elapsed
		scheduled=r.elapsed+reaction
	if choice!=lane and not ignored and r.elapsed>=scheduled:
		target=choice
		opportunity=-1

func indicate():
	if lane!=target: return target
	return opportunity if opportunity>=0 and not ignored else lane

func decide(field,r):
	if r.elapsed<launch or r.recovery or r.start:
		brake=false
		gas=false
		nitro=false
		steer=0.
		return
	if wait: wait-=1
	var s=floori(r.distance/250.)
	if sector!=s:
		sector=s
		variance=rng.randf_range(-.012,.012)
	if (r.elapsed+r.entrant)%4==0:
		if r.forming: r.forming=r.distance<15. and r.elapsed<240
		else: plan(field,r)
	brake=false
	var offset=0. if r.forming else Run.LANES[target]-r.x
	if lane!=target and absf(offset)<.18:
		lane=target
		wait=60
	var v=maxf(0.,r.speed/3.6)
	var runway=INF
	for other in field.cars:
		if other==r or other.finished or other.recovery or other.shield>Run.HZ*2: continue
		var d=field.delta(r,other)
		if absf(d)>230.: continue
		var gap=absf(d)-Run.Spec.LENGTH[r.model]-Run.Spec.LENGTH[other.model]
		var u=other.speed/3.6
		var lateral=other.x-r.x
		var drift=clampf(other.chassis.lateral*.32,-2.,2.)
		var next_x=other.x+drift
		# If a lane closes before we cross the divider, abandon the pass
		# only if returning to the original lane is still safe.
		if lane!=target and absf(offset)>1.75 and gap<maxf(2.,signf(d)*(v-u)+2.):
			var dest=Run.LANES[target]
			if dest>=minf(other.x,next_x)-2.45 and dest<=maxf(other.x,next_x)+2.45:
				if space(field,r,lane,true)>-INF:
					target=lane
					wait=60
					opportunity=-1
					offset=Run.LANES[lane]-r.x
				elif d>0.: brake=true
		if d<=0.: continue
		# Check the lateral sweep during a cut-in, including the first
		# fraction of our own lane change. Don't brake for a parallel car.
		var approach=lateral+drift-clampf(offset,-1.6,1.6)
		if minf(lateral,approach)>2.38 or maxf(lateral,approach)<-2.38: continue
		var reserve=safe_distance(v,u,r.chassis.grip,r.chassis.grade)+maxf(0.,r.speed-r.base)/6.
		var closing=maxf(.01,v-u)
		runway=minf(runway,(gap-reserve)/maxf(closing,6.))
		if (gap<reserve and v>u+.35) or (gap<1.3 and u<v+.01):
			brake=true
	steer=clampf(offset*1.65-r.steer*.35,-1.,1.)
	var cap=minf(Run.CAPS[r.level],r.opts.limit)
	# The optional governor already applies to all four cars. Scaling
	# that limit by personality again makes even High lose to held gas.
	var aim=minf(cap,Run.CAPS[r.level]*minf(1.,pace+variance+[0.,.008,.025][skill]))
	if r.base<aim-1.95 or aim>=cap: gas=true
	elif r.base>=aim: gas=false
	var stuck=r.speed<.5 and (runway>3. or (lane!=target and space(field,r,target,true)>0.))
	stalled=stalled+1 if stuck else 0
	if brake:
		gas=false
		nitro=false
		clear_ticks=0
		return
	clear_ticks+=1
	var left=(r.finish_m-r.nose())/maxf(1.,cap/3.6)
	var window=[.95,.82,.50,1.][style]
	var threshold=RESERVE[skill]+(.35 if style==0 else 0.)
	if not nitro and r.fuel>=([.72,.56,.46,.94][style]*6000 if left>7. else 700):
		nitro=runway>=threshold and clear_ticks>=reaction and (r.base>cap*window-.5 or left<6.)
		if style==3 and left<21. and left>6.: nitro=false
	if r.locked or runway<.65 or r.opts.limit<=cap or not r.fuel: nitro=false
	if nitro: gas=true
