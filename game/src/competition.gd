extends RefCounted
# Closed course. Each Run owns a chassis. There is one clock, one field
# and no traffic recycling. The player's traffic array is a render snapshot.
const Run=preload("run.gd")
const Driver=preload("cpu_driver.gd")
const Spec=Run.Spec
const Tour=Run.Tour
const LEVELS=["Low","Medium","High"]
const NAMES=["You","Nova","Blaze","Rio"]
const COLORS=["#34ceff","#ffcc31","#ff6047","#76eeae"]
# Line up all four front bumpers on the same timing plane. The grid number
# orders exact ties only. Everyone has an unobstructed path to launch.
const SIZE=4
const LAP=TAU*Tour.R
var cars=[]
var grid=[]
var brains=[null]
var order=[]
var pairs=[]
var segment_start=[0.,0.,0.,0.]
var segment_s=[0.,0.,0.,0.]
var segment_x=[0.,0.,0.,0.]
var difficulty:int
var race_seed:int
var time_of_day:int
var ticks=0
var clock=0
var rank=1
var cue=""
var cue_until=0
var closed=false
var confirmed_rank=1
var pending_rank=1
var stable_ticks=0
var use_visuals=true

static func shuffle(values,rng):
	for i in range(values.size()-1,0,-1):
		var j=rng.randi_range(0,i)
		var a=values[j]
		values[j]=values[i]
		values[i]=a

func _init(opts,tier,route,clock_tick,seed_value,model,skill,daylight,visuals=true):
	race_seed=seed_value
	clock=clock_tick
	difficulty=skill
	time_of_day=daylight
	use_visuals=visuals
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	grid=range(SIZE)
	shuffle(grid,rng)
	var pool=range(9)
	pool.erase(model)
	shuffle(pool,rng)
	var styles=range(4)
	shuffle(styles,rng)
	# The field can be cautious or quick. Draw once before the countdown,
	# independently of the player, and keep each rival's driving style.
	var field_pace=rng.randf_range(-.052,.100) if difficulty==2 else 0.
	# The preview lists lanes from the left shoulder to the right.
	for i in SIZE:
		var lane=grid.find(i)
		var r=Run.new(opts,tier,route,false,clock_tick,seed_value,model if i==0 else pool[i-1],i)
		r.line_drag=[.014,.022,.044][difficulty]
		cars.append(r)
		if r.tour: r.finish_m=LAP
		if i:
			r.opts.cruise=false
			r.cruising=false
			brains.append(Driver.new(seed_value^(i*76543),difficulty,styles[i-1],lane))
			brains[i].set_course(tier,r.finish_m)
			brains[i].pace+=field_pace
		r.x=Run.LANES[lane]
		r.forming=i!=0
		r.last_safe=r.x
		r.prev_x=r.x
		r.distance=-Spec.LENGTH[r.model]
		r.prev_distance=r.distance
		if r.tour:
			r.tour.stars.clear()
			r.ring_pose()
			r.ring_pose()
		r.pickups.cell=-100
		r.pickups.refresh(r)
		for j in i: pairs.append({"a":j,"b":i,"first":{},"second":{},"ghost":false})
		if i and visuals:
			cars[0].traffic.append({"model":r.model,"number":100000+i,"city":NAMES[i],"id":i,"color":COLORS[i],"turn":0,"back":false})
	order=grid.duplicate()
	rank=place(0)
	confirmed_rank=rank
	pending_rank=rank
	cars[0].race_result={"size":SIZE,"key":"v4/%d/%d/%d/%d/%d/%d/%d/%d/%d"%[route,roundi(cars[0].finish_m),tier,skill,opts.limit,int(opts.assist),int(opts.slow),int(opts.cruise),daylight],"seed":seed_value,"slot":rank,"difficulty":skill,"route":route,"tier":tier,"length":int(opts.length_m),"day":daylight,"car":model}
	if visuals: snapshot()

func delta(a,b):
	var d=b.distance-a.distance
	return wrapf(d,-LAP*.5,LAP*.5) if a.tour else d

func place(id):
	var p=order.find(id)
	if cars[id].finished:
		while p>0 and cars[order[p-1]].finish_us==cars[id].finish_us: p-=1
	return p+1

func ahead(i,j):
	var a=cars[i]
	var b=cars[j]
	if a.finished!=b.finished: return a.finished
	return a.finish_us<b.finish_us if a.finished else a.nose()>b.nose()+.000001

func standings():
	# Stable insertion keeps the previous order at an exact live tie.
	for i in range(1,SIZE):
		var j=i
		while j>0 and ahead(order[j],order[j-1]):
			var id=order[j]
			order[j]=order[j-1]
			order[j-1]=id
			j-=1
	var now=place(0)
	# The table updates immediately. Hold the audio/visual pass cue until
	# the new order persists for a quarter second, avoiding nose-to-nose chatter.
	rank=now
	if now!=pending_rank:
		pending_rank=now
		stable_ticks=0
	stable_ticks+=1
	if stable_ticks==15:
		var player=cars[0]
		if now<confirmed_rank and ticks>120 and ticks>=cue_until and not player.recovery and not player.finished:
			cue="Overtake!   %d / %d"%[now,SIZE]
			cue_until=ticks+85
			player.events.append("pass")
		confirmed_rank=now
	if cars[0].finished and not closed:
		closed=true
		var r=cars[0]
		var tied=0
		for other in cars:
			if other.finish_us==r.finish_us: tied+=1
		r.race_result.merge({"place":rank,"tie":tied,"time":r.finish_us,"gap":r.finish_us-cars[order[0]].finish_us,"points":r.score(),"items":r.pickups.count,"peak":r.stats.peak,"hits":r.stats.hits})

func snapshot():
	var player=cars[0]
	for i in range(1,SIZE):
		var t=player.traffic[i-1]
		var r=cars[i]
		t.d=delta(player,r)
		t.old_d=t.d+(r.prev_distance-r.distance)-(player.prev_distance-player.distance)
		t.x=r.x
		t.old_x=r.prev_x
		t.v=r.speed/3.6
		t.velocity=t.v
		t.hidden=r.finished or r.recovery>0
		t.brake=r.braking
		t.rpm=r.rpm
		t.pitch=r.chassis.pitch
		t.roll=r.chassis.roll
		t.steer=r.chassis.steer_angle
		if t.get("revision",-1)!=r.chassis.revision:
			t.revision=r.chassis.revision
			t.dents=r.chassis.dents
			t.damaged=r.health<100
		t.shield=r.protection_strength()
		t.blink_off=r.shield_blink_off()
		t.lane=brains[i].lane
		t.to=brains[i].indicate()
		t.turn=15+(r.elapsed-brains[i].signal_tick)%30 if t.to!=t.lane else 0
		t.twist=r.chassis.yaw+r.direction*Spec.STEER_YAW
		if r.tour:
			t.before=r.tour.before
			t.pos=r.tour.pos
			t.orbit=r.tour.yaw

# A returning driver needs room on both sides of the landing point.
# Prefer the largest gap after accounting for a full second of approach.
func rejoin(r):
	var best=-INF
	# Prefer the current lane on ties. Re-evaluating at Go should not
	# teleport a driver across a clear road after the countdown.
	var preferred=r.x
	for x in Run.LANES:
		var gap=200.
		for q in cars:
			if r==q or q.finished: continue
			var end=q.x+clampf(q.chassis.lateral,-3.5,3.5)
			if q.entrant and not q.forming: end=Run.LANES[brains[q.entrant].target]
			if x<minf(q.x,end)-2.55 or x>maxf(q.x,end)+2.55: continue
			var d=delta(r,q)
			var closing=maxf(0.,-signf(d)*q.speed/3.6)
			gap=minf(gap,absf(d)-closing-Spec.LENGTH[q.model]-Spec.LENGTH[r.model])
		# A driver has already seen this lane through the countdown. Keep
		# it if the projected gap remains clear despite rivals changing lanes.
		if r.recovery==1 and x==preferred and gap>=40.:
			r.last_safe=x
			break
		if gap>best or (gap==best and absf(x-preferred)<absf(r.last_safe-preferred)):
			best=gap
			r.last_safe=x
	r.forming=false
	if r.entrant: brains[r.entrant].reset_lane(Run.LANES.find(r.last_safe))

func assist(r):
	r.safe_cap=INF
	if r.level>=2 and not r.opts.assist and not r.opts.slow: return
	for q in cars:
		if q==r or q.finished or q.recovery or q.shield>Run.HZ*2 or absf(q.x-r.x)>2.38: continue
		var d=delta(r,q)
		if d>0 and (q.speed<r.speed or d<Spec.LENGTH[r.model]+Spec.LENGTH[q.model]+1.):
			r.safe_cap=minf(r.safe_cap,r.following_speed({"model":q.model},d,maxf(0.,q.speed/3.6),r.opts.limit))

func step(gas,reverse,turn,brake,boost):
	for i in SIZE:
		var r=cars[i]
		if i: r.events.clear()
		if r.finished: continue
		if r.recovery==121 or r.recovery==1:
			rejoin(r)
			if r.recovery==1:
				r.x=r.last_safe
				if r.tour: r.ring_pose()
				r.chassis.sample(r)
		if i:
			brains[i].decide(self,r)
		assist(r)
	if cars[0].start:
		for r in cars: r.step(false,false,0.,false,false)
		return
	ticks+=1
	clock=(clock+1)%36000
	for r in cars:
		if r.finished: continue
		var restarting=r.recovery==1
		if not r.entrant:
			r.step(gas,reverse,turn,brake,boost)
		else:
			var b=brains[r.entrant]
			if b.stalled>=300:
				r.crash()
				b.stalled=0
			r.step(b.gas,false,b.steer,b.brake,b.nitro)
		if restarting: r.shield+=1
		r.world=clock
	resolve()
	for r in cars:
		if r.finished: continue
		if r.tour:
			r.ring_pose()
			if r.gates<10 and r.prev_distance+Spec.LENGTH[r.model]<(r.gates+1)*LAP/10. and r.nose()>=(r.gates+1)*LAP/10.: r.gates+=1
		if r.shield and not r.recovery: r.shield-=1
		if not r.recovery: r.pickups.advance(r)
		if r.nose()>=r.finish_m and (not r.tour or r.gates==10) and not r.recovery and r.speed>0.:
			r.finish_us=roundi((ticks-1+crossing(r))*1000000./60.)
			r.finished=true
			r.distance=r.finish_m-Spec.LENGTH[r.model]
			r.events.append("finish")
			if r.entrant and cue_until<=ticks and not cars[0].finished:
				cue=NAMES[r.entrant]+" finished"
				cue_until=ticks+90
	standings()
	if use_visuals: snapshot()

func crossing(r):
	var id=r.entrant
	var advance=r.distance-segment_s[id]
	if advance<=0. or r.nose()<r.finish_m: return 1.
	return lerpf(segment_start[id],1.,clampf((r.finish_m-Spec.LENGTH[r.model]-segment_s[id])/advance,0.,1.))

# Continuous relative motion, including a pair straddling the World Tour seam.
func displacement(r,t):
	var i=r.entrant
	var v=Vector2(segment_x[i]-r.x,segment_s[i]-r.distance)
	return v*((1.-t)/maxf(.0000001,1.-segment_start[i]))

func contact_time(p,t):
	var a=cars[p.a]
	var b=cars[p.b]
	if a.finished or b.finished or a.recovery or b.recovery:
		p.ghost=false
		return INF
	var d=delta(a,b)
	if absf(d)>11. or absf(b.x-a.x)>4.:
		p.ghost=false
		return INF
	var end=Vector2(b.x-a.x,d)
	var start=end+displacement(b,t)-displacement(a,t)
	var fa=Vector2.DOWN.rotated(-a.direction*Spec.STEER_YAW-a.chassis.yaw)
	var fb=Vector2.DOWN.rotated(-b.direction*Spec.STEER_YAW-b.chassis.yaw)
	var at=Spec.sweep(start,end,fa,fb,a.model,b.model)
	if a.shield or b.shield or p.ghost:
		p.ghost=at>=0.
		return INF
	if at<0.: return INF
	var instant=lerpf(t,1.,at)
	if instant>minf(crossing(a),crossing(b)): return INF
	p.offset=start.lerp(end,at)
	return instant

func resolve():
	for r in cars:
		segment_start[r.entrant]=0.
		segment_x[r.entrant]=r.prev_x
		segment_s[r.entrant]=r.prev_distance
	# Resolve the earliest hit, then sweep again from its time, including
	# any new collisions from recoil. Pair order breaks simultaneous ties.
	var t=0.
	var done=0
	for iteration in pairs.size():
		var earliest=INF
		var chosen=-1
		for index in pairs.size():
			if done & (1<<index): continue
			var at=contact_time(pairs[index],t)
			if at<earliest:
				earliest=at
				chosen=index
		if chosen<0: break
		t=earliest
		done|=1<<chosen
		var p=pairs[chosen]
		p.time=t
		impact(p)

func impact(p):
	var a=cars[p.a]
	var b=cars[p.b]
	var offset=p.offset
	var length=Spec.LENGTH[a.model]+Spec.LENGTH[b.model]
	var width=Spec.WIDTH[a.model]+Spec.WIDTH[b.model]
	var side=absf(offset.x)/width>absf(offset.y)/length
	var normal=Vector2(signf(offset.x),0.) if side else Vector2(0.,signf(offset.y))
	if normal==Vector2.ZERO: normal=Vector2.DOWN
	var va=Vector2(a.chassis.lateral,a.speed/3.6)
	var vb=Vector2(b.chassis.lateral,b.speed/3.6)
	var c=(va-vb).dot(normal)
	var impulse=1.12*maxf(0.,c)/(1./a.chassis.mass+1./b.chassis.mass)
	for r in [a,b]:
		var first=r==a
		var n=-normal if first else normal
		var q=b if first else a
		var body=r.chassis
		var share=q.chassis.mass/(body.mass+q.chassis.mass)
		var dv=n*impulse/body.mass
		var id=r.entrant
		var impact_position=displacement(r,p.time)
		segment_s[id]=r.distance+impact_position.y
		segment_x[id]=r.x+impact_position.x
		segment_start[id]=p.time
		var before=r.speed
		if c>.15:
			body.impulse(dv.x,clampf(offset.y,-Spec.LENGTH[r.model],Spec.LENGTH[r.model]),offset.x*.5,dv.y)
			var memory=p.first if first else p.second
			if side:
				var depth=clampf(offset.y*(-.5 if first else .5),-Spec.LENGTH[r.model]*.89,Spec.LENGTH[r.model]*.89)
				r.rub(-n.x,depth,(va-vb).length(),3+mini(4,int((va-vb).length()/16.)),memory)
			else:
				r.base=clampf(before+dv.y*3.6,0.,minf(r.opts.limit,Run.CAPS[r.level]))
				r.slow_to(r.base)
				var loss=100 if va.y*vb.y<0 else clampi(roundi(7.+1.35*c*clampf(2.*share,.78,1.22)),8,80)
				if c>2. and not r.shield and not r.recovery:
					var lateral=offset.x*(1. if first else -1.)
					r.spark_contact(signf(lateral) if absf(lateral)>.2 else 0.,n.y*Spec.LENGTH[r.model],c)
				r.damage(loss,memory,"bump")
				if r.damage_tick==r.elapsed: body.dent(0.,n.y*Spec.LENGTH[r.model],loss)
			r.distance+=(r.speed-before)*(1.-p.time)/216.
		if r.recovery: r.distance=minf(r.distance,r.finish_m-Spec.LENGTH[r.model]-.01)
	var separation=Vector2(b.x-a.x,delta(a,b))
	var overlap=(width if side else length)+.015-separation.dot(normal)
	if overlap<=0.: return
	var fraction=b.chassis.mass/(a.chassis.mass+b.chassis.mass)
	if side:
		var initial=a.x
		a.x=clampf(a.x-normal.x*overlap*fraction,-7.25,7.25)
		b.x=clampf(b.x+normal.x*overlap+a.x-initial,-7.25,7.25)
		a.x=clampf(b.x-normal.x*(width+.015),-7.25,7.25)
	else:
		# Only the trailing car moves back. Depenetration cannot cross the line.
		var behind=a if normal.y>0 else b
		behind.distance-=overlap
