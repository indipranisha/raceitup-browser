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
var pending=-1

func _init(seed_value,level,personality,start_lane):
	rng.seed=seed_value
	skill=level
	style=personality
	lane=start_lane
	target=lane
	launch=rng.randi_range([27,15,7][skill],[48,33,18][skill])
	reaction=rng.randi_range([18,10,5][skill],[30,18,10][skill])
	pace=rng.randf_range([.889,.903,.932][skill],[.99,.989,1.][skill])

func safe_distance(v,u,grip,grade):
	var braking=maxf(5.,78./3.6*grip+9.81*grade)
	var reserve=v*reaction/60.+maxf(0.,v*v/(2.*braking)-u*u/48.)
	return 2.+maxf(v*(HEADWAY[skill]+(.16 if style==0 else 0.)),reserve)

# Compare projected progress over three seconds. Reservations are made from
# the common snapshot in grid order, so two racers can't claim the same gap.
func space(field,r,index,changing):
	var x=Run.LANES[index]
	var v=maxf(0.,r.speed/3.6)
	var reach=3.*minf(r.opts.limit,Run.CAPS[r.level]+60.)/3.6
	for other in field.cars:
		if other==r or other.finished or other.recovery or other.shield: continue
		var d=field.delta(r,other)
		var margin=Run.Spec.WIDTH[r.model]+Run.Spec.WIDTH[other.model]+.4
		var end=other.x+clampf(other.chassis.lateral,-3.5,3.5)
		if other.entrant:
			end=Run.LANES[field.brains[other.entrant].target]
		if x<minf(other.x,end)-margin or x>maxf(other.x,end)+margin: continue
		var gap=absf(d)-Run.Spec.LENGTH[r.model]-Run.Spec.LENGTH[other.model]
		var u=other.speed/3.6
		if d<0:
			if changing and gap<maxf(3.,(u-v)*3.+3.): return -INF
		else:
			if changing and gap<maxf(4.,(v-u)*3.+3.): return -INF
			reach=minf(reach,gap+u*3.-safe_distance(v,u,r.chassis.grip,r.chassis.grade))
	return reach

func plan(field,r):
	if lane!=target or wait>0: return
	var best=space(field,r,lane,false)+2.
	var choice=lane
	for candidate in [lane-1,lane+1]:
		if candidate<0 or candidate>3: continue
		var room=space(field,r,candidate,true)
		if room>best:
			best=room
			choice=candidate
	if opportunity!=choice:
		opportunity=choice
		ignored=rng.randf()<MISSED[skill]*(.5 if style==1 else 1.)
		pending=choice
		scheduled=r.elapsed+reaction
	if ignored and r.speed<5. and r.elapsed>=scheduled+90: ignored=false
	if choice!=lane and pending==choice and not ignored and r.elapsed>=scheduled:
		target=choice
		opportunity=-1

func decide(field,r):
	brake=false
	if r.elapsed<launch or r.recovery or r.start:
		gas=false
		nitro=false
		steer=0.
		return
	if wait: wait-=1
	var s=floori(r.distance/250.)
	if sector!=s:
		sector=s
		variance=rng.randf_range(-.012,.012)
	if (r.elapsed+r.entrant)%4==0: plan(field,r)
	var offset=Run.LANES[target]-r.x
	if lane!=target and absf(offset)<.18:
		lane=target
		wait=60
	var v=maxf(0.,r.speed/3.6)
	var runway=INF
	for other in field.cars:
		if other==r or other.finished or other.recovery or other.shield: continue
		var d=field.delta(r,other)
		if absf(d)>230.: continue
		var gap=absf(d)-Run.Spec.LENGTH[r.model]-Run.Spec.LENGTH[other.model]
		var u=other.speed/3.6
		var lateral=other.x-r.x
		if lane!=target and absf(other.x-Run.LANES[target])<2.5 and gap<maxf(1.,signf(d)*(v-u)+1.):
			if absf(offset)>1.75:
				target=lane
				wait=60
				offset=Run.LANES[lane]-r.x
		if d<=0. or absf(lateral)>2.38: continue
		var reserve=safe_distance(v,u,r.chassis.grip,r.chassis.grade)+maxf(0.,r.speed-r.base)/6.
		var closing=maxf(.01,v-u)
		runway=minf(runway,(gap-reserve)/maxf(closing,6.))
		if (gap<reserve and v>u+.35) or (gap<1.3 and u<v+.01):
			brake=true
	steer=clampf(offset*1.65-r.steer*.35,-1.,1.)
	var cap=minf(Run.CAPS[r.level],r.opts.limit)
	var aim=cap*minf(1.,pace+variance)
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
