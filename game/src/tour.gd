extends RefCounted
# One continuous coordinate system in metres, shared by driving and scenery.
const R=420.0
const INNER=287.0
const STEP=TAU/10
const NAMES=["Paris","London","New York","Giza","Dubai","Agra","Swiss Alps","Mount Fuji","Sydney","Island Bay"]
const BIOMES=[3,3,3,0,3,1,4,2,0,0]
const DISTANCES=[-38,46,56,76,59,-46,141,132,42,34]
const Spec=preload("vehicle_spec.gd")
var pos=Vector2.ZERO
var before=Vector2.ZERO
var yaw=0.0
var old_yaw=0.0
var region=0
var safe=Vector2.ZERO
var safe_yaw=0.0
var stars=[]
var found={}
var seen={}
var vehicles=[]
var crossing=false
var link_angle=0.0
var destination=0.0
# Four scenic crossings away from the landmark and tunnel footprints.
const PASSES=[2,4,8,9]
const PASS_OFFSET=-.24
var passes={}
var gates=0
var next_gate=0
var gate_time=0
var message=""
var notice=0

static func radial(a):
	return Vector2(cos(a),-sin(a))
static func angle(p):
	return atan2(-p.y,p.x)
static func facing(a):
	return Vector2(-sin(a),-cos(a))
static func zone(p):
	return posmod(roundi(angle(p)/STEP),10)
static func rise(p):
	var t=clampf(1.0-p.distance_to(radial(6*STEP)*R)/201.0,0.0,1.0)
	return 22*t*t*(3-2*t)
static func point(p):
	return Vector3(p.x,rise(p),p.y)
static func centre(id):
	return radial(id*STEP)*(R+DISTANCES[id])
static func lane(p):
	return R if p.length()>(R+INNER)/2 else INNER
static func connector(p):
	var a=angle(p)
	var regular=(floorf(a/STEP)+.5)*STEP
	var sector=roundi(a/STEP)
	if posmod(sector,10) in PASSES:
		var extra=(sector+PASS_OFFSET)*STEP
		if absf(a-extra)<absf(a-regular): return extra
	return regular

func enclosure():
	if region not in [3,6,7]: return 0.
	var edge=absf(angle_difference(angle(pos),region*STEP))*INNER
	return (1.-smoothstep(30.,44.,edge))*(1.-smoothstep(8.,14.,absf(pos.length()-INNER)))
static func gate(i):
	return radial((i+0.12)*STEP)*(R-5.25)
func _init(r):
	yaw=-0.266
	pos=radial(yaw)*(R-5.25)
	safe=pos
	safe_yaw=yaw
	before=pos
	old_yaw=yaw
	for i in 10:
		stars.append(radial(i*STEP)*(R-5.25))
		stars.append(radial((i+0.34)*STEP)*(INNER+2.0))
		stars.append(radial((i+0.5)*STEP)*((R+INNER)*0.5))
	# A sparse two-way highway. No traffic on the hidden loop or shortcuts.
	for i in r.traffic.size():
		var t=r.traffic[i]
		t.orbit=yaw+(i+1.0)*TAU/(r.traffic.size()+1)
		t.pos=radial(t.orbit)*(R+(-1.75 if t.v>0 else 1.75))
		t.before=t.pos
		vehicles.append(t)

# Follow the chosen ring or connector, including the exit of a shortcut.
func ahead_on_road(metres,offset):
	var radius=pos.length()
	var ring=lane(pos)
	var a=angle(pos)
	var direction=1. if facing(a).dot(facing(yaw))>=0 else -1.
	if crossing or absf(radius-ring)>8.:
		a=link_angle if crossing else connector(pos)
		var inward=destination==INNER if crossing else facing(yaw).dot(radial(a))<0
		ring=INNER if inward else R
		var remaining=absf(radius-ring)
		if metres<remaining:
			return radial(a)*move_toward(radius,ring,metres)
		metres-=remaining
		direction=1.
	return radial(a+direction*metres/(ring+offset))*(ring+offset)

# Choose an objective on the current road first, then the next junction
# that leads to an undiscovered connector star or the other ring.
func guidance(assisted):
	if crossing: return "Follow the crossing to the next road"
	if found.size()==30 and passes.size()==4: return "All stars and passes!   •   Gates %d / 10"%next_gate
	var outer=lane(pos)==R
	var a=angle(pos)
	var radius=pos.length()
	var nearest=INF
	var target=-1
	for i in 10:
		var id=i*3+(0 if outer else 1)
		if found.has(id): continue
		var ahead=fposmod(angle(stars[id])-a,TAU)*radius
		if ahead<nearest:
			nearest=ahead
			target=i
	if target>=0:
		var side="Inside lane" if outer else "Move right of centre"
		return "%s star  •  %d m  •  %s"%[NAMES[target],roundi(nearest),side]
	var need_ring=false
	for i in 10:
		if not found.has(i*3+(1 if outer else 0)): need_ring=true
	var direction="left" if outer else "right"
	var action="Tap" if assisted else "Hold"
	var next_turn=INF
	var label="Crossing"
	for i in 10:
		var link=(i+.5)*STEP
		var dist=fposmod(link-a,TAU)*radius
		if dist<next_turn and (not found.has(i*3+2) or need_ring):
			label="Crossing"
			next_turn=dist
		if i in PASSES and not passes.has(i):
			var scenic=fposmod((i+PASS_OFFSET)*STEP-a,TAU)*radius
			if scenic<next_turn:
				next_turn=scenic
				label="Scenic pass"
	if next_turn<16.: return "%s %s now  •  %s"%[action,direction,label]
	return "%s in %d m  •  %s %s at turn"%[label,roundi(next_turn),action,direction]

func announce(text):
	message=text
	notice=110

func move_clear(r,t):
	r.clear_response(t)
	t.erase("touched")
	t.pass=false
	t.orbit+=.65
	# Avoid stacking two rivals when clearing the respawn lane.
	for attempt in vehicles.size():
		var occupied=false
		for other in vehicles:
			if not is_same(other,t) and signf(other.v)==signf(t.v) and absf(angle_difference(t.orbit,other.orbit))*R<32.:
				occupied=true
				break
		if not occupied: break
		t.orbit+=.09
	t.pos=radial(t.orbit)*(R+(-1.75 if t.v>0 else 1.75))
	t.before=t.pos
	t.velocity=t.v

func restore(r):
	crossing=false
	pos=safe
	yaw=safe_yaw
	before=pos
	old_yaw=yaw
	for t in vehicles:
		if t.pos.distance_to(pos)<60: move_clear(r,t)

func shield_conflict(r,t):
	# On a ring the chord cuts across lanes. Predict in metres along the
	# road instead. On junctions use a swept test in world coordinates.
	var angle_now=angle(pos)
	var heading=facing(yaw)
	var road=facing(angle_now)
	if absf(road.dot(heading))>.97 and absf(pos.length()-R)<8.:
		var ahead=angle_difference(angle_now,t.orbit)*R
		var closing=r.speed/3.6*heading.dot(road)-t.velocity
		var span=Spec.LENGTH[r.model]+Spec.LENGTH[t.model]+1.
		var gain=r.exit_gain()*heading.dot(road)
		var end=ahead-closing-gain
		if minf(ahead,minf(ahead-closing,end))>span or maxf(ahead,maxf(ahead-closing,end))< -span: return false
		var offset=pos.length()-t.pos.length()
		var drift=clampf(heading.dot(radial(angle_now))*r.speed/3.6,-3.5,3.5)
		var width=Spec.WIDTH[r.model]+Spec.WIDTH[t.model]+.34
		return minf(offset,offset+drift)<width and maxf(offset,offset+drift)>-width
	var delta=t.pos-pos
	var axis=facing(t.orbit)
	return Spec.sweep(delta,delta+axis*t.velocity-heading*r.speed/3.6,heading,axis,r.model,t.model)>=0

func drive(r,dz,turn):
	before=pos
	old_yaw=yaw
	if notice: notice-=1
	var a=angle(pos)
	var radius=pos.length()
	var target=lane(pos)
	var gap=radius-target
	var road_angle=a if facing(a).dot(facing(yaw))>=0 else a+PI
	var sign_travel=1 if dz>=0 else -1
	var direction=signf(facing(a).dot(facing(road_angle)))

	var steering=r.chassis.yaw_rate/maxf(.1,absf(r.speed)/3.6)*sign_travel
	# A single tap toward a marked junction guides young drivers through
	# the turn. Reverse cancels the assist so a driver can back out.
	var link=connector(pos)
	var ahead=angle_difference(a,link)*radius
	var inward_turn=-1 if target==R else 1
	if dz<0: crossing=false
	if not crossing and r.opts.get("junctions",true) and dz>0 and turn==inward_turn and direction>0 and absf(gap)<7.75 and ahead>=-2 and ahead<16:
		crossing=true
		link_angle=link
		destination=INNER if target==R else R
	if crossing:
		var entry=link_angle+(PI/2 if destination==INNER else -PI/2)
		var point_on_link=radial(link_angle)*move_toward(radius,destination-5.25,7.0)
		var diff=point_on_link-pos
		var desired=angle(diff)-PI/2 if diff.length()>.01 else entry
		if absf(radius-(destination-5.25))<2.75:
			desired=link_angle
			if absf(angle_difference(yaw,desired))<.26: crossing=false
		yaw=lerp_angle(yaw,desired,minf(.42,absf(dz)*.42))
	# Free steering with gentle path following along either circular road.
	elif not turn and absf(gap)<8.8 and absf(angle_difference(yaw,road_angle))<0.59:
		# Follow road curvature at the driver's chosen lateral offset.
		var centre=clampf(floorf(gap/3.5)*3.5+1.75,-5.25,5.25)
		var correction=clampf((gap-centre)*.13,-.22,.22)*sign_travel if r.opts.assist else 0.0
		yaw=road_angle+direction*(dz/(2.0*radius)+correction)
	elif not turn and absf(angle_difference(a,connector(pos)))*radius<8.0:
		var approach=connector(pos)+PI/2
		if facing(approach).dot(facing(yaw))<0: approach+=PI
		if absf(angle_difference(yaw,approach))<0.57:
			yaw=lerp_angle(yaw,approach,minf(0.25,absf(dz)*0.24))
	else: yaw-=steering*dz
	var candidate=pos+facing(yaw)*dz+radial(yaw)*(r.chassis.kick*r.DT)
	var distance=candidate.length()
	var valid=distance>INNER-7.9 and distance<R+7.75
	if distance>INNER+7.9 and distance<R-7.75:
		var sideways=absf(angle_difference(angle(candidate),connector(candidate)))*distance
		valid=sideways<9
	# Soft turnback along beaches and lake shores, including at walking speed.
	if not valid:
		# Project the boundary normal onto the car's right axis.
		var normal=radial(angle(candidate))*signf(distance-target)
		if distance>INNER+7.9 and distance<R-7.75:
			var road=connector(candidate)
			normal=facing(road)*signf(candidate.dot(facing(road)))
		r.brush_edge(signf(normal.dot(radial(yaw))),24.)
		var inward=radial(a)*signf(target-radius)*sign_travel
		yaw=lerp_angle(yaw,angle(inward)-PI/2,0.12)
		candidate=before
		r.trim_travel(dz)
		dz=0.
		if r.recovery: return
	pos=candidate
	region=zone(pos)
	if region in PASSES and not passes.has(region) and absf(distance-(R+INNER)*.5)<3.:
		var side=angle_difference(angle(pos),(region+PASS_OFFSET)*STEP)
		if absf(side)*distance<9.:
			passes[region]=true
			var complete=passes.size()==PASSES.size()
			announce("All scenic passes!" if complete else "Scenic pass  %d / %d"%[passes.size(),PASSES.size()])
			r.events.append("level" if complete else "stamp")
	if not crossing and absf(pos.length()-target)<6.5:
		safe=radial(angle(pos))*(target-5.25)
		safe_yaw=angle(pos)
	if resolve_traffic(r,dz): return
	if not seen.has(region):
		seen[region]=true
		if seen.size()==10: announce("All ten places!")
	for i in stars.size():
		if not found.has(i) and pos.distance_squared_to(stars[i])<14:
			found[i]=true
			r.events.append("stamp")
			announce("All 30 stars!" if found.size()==30 else "Star!  %d / 30"%found.size())
	if gate_time>0:
		gate_time-=1
		if gate_time==0: next_gate=0
	if pos.distance_to(gate(next_gate))<5.7:
		if next_gate==0: gate_time=60*240
		next_gate=(next_gate+1)%10
		announce("Gate %d / 10"%(next_gate if next_gate else 10))
		r.events.append("tick")
		if not next_gate:
			gates+=1
			gate_time=0
			announce("World circuit!")
			r.events.append("level")

# Move every vehicle before resolving impacts. A side brush cannot hide a
# simultaneous head-on impact, or award a near miss on the same tick.
func resolve_traffic(r,dz):
	var heading=facing(yaw)
	var best=2.
	var target
	var best_axis
	var graze=false
	var passes=0
	for t in vehicles:
		t.before=t.pos
		r.settle(t)
		t.velocity=t.v+t.get("surge",0.)
		var travel=facing(t.orbit)*signf(t.v)
		var lead=(before-t.before).dot(travel)
		if lead>0. and lead<28. and travel.dot(heading)>.65 and absf(before.length()-t.before.length())<2.1:
			var room=maxf(0.,lead-Spec.LENGTH[r.model]-Spec.LENGTH[t.model]-.32)
			t.velocity=signf(t.v)*minf(absf(t.velocity),room*1.45)
		# Use the arc gap across the zero-angle seam. Followers slow down
		# for queued traffic even when the player is on a different ring.
		for ahead in vehicles:
			if is_same(t,ahead) or signf(t.v)!=signf(ahead.v): continue
			var gap=angle_difference(t.orbit,ahead.orbit)*R*signf(t.v)
			if gap<=0. or gap>65.: continue
			var space=gap-Spec.LENGTH[t.model]-Spec.LENGTH[ahead.model]-4.
			t.velocity=signf(t.v)*minf(absf(t.velocity),maxf(0.,space*.85))
	for t in vehicles:
		t.orbit+=t.velocity*r.DT/R
		t.pos=radial(t.orbit)*(R+(-1.75 if t.v>0 else 1.75)+t.get("drift",0.))
		if r.shield>0 and r.shield<=r.HZ and shield_conflict(r,t):
			move_clear(r,t)
			continue
		if t.pos.distance_squared_to(pos)>81:
			t.pass=false
			continue
		var axis=facing(t.orbit-t.get("twist",0.))
		var old=t.before-before
		var now=t.pos-pos
		var hit=Spec.sweep(old,now,heading,axis,r.model,t.model)
		if hit>=0:
			if r.shield:
				move_clear(r,t)
				continue
			t.pass=true
			var side=r.is_graze(old.lerp(now,hit),heading,axis,t.model)
			if hit==0. and not side and old.dot(heading)*(now-old).dot(heading)>0.: continue
			if best>1. or (graze and not side) or (side==graze and hit<best):
				best=hit
				target=t
				best_axis=axis
				graze=side
		elif not t.pass and old.dot(axis)*now.dot(axis)<=0:
			t.pass=true
			if not r.shield and dz>0 and absf(now.dot(axis.orthogonal()))<Spec.WIDTH[t.model]+Spec.WIDTH[r.model]+.75:
				passes+=1
	if best>1.:
		r.stats.passes+=passes
		for i in passes: r.events.append("pass")
		return false
	var delta=(target.before-before).lerp(target.pos-pos,best)
	var right=radial(target.orbit)
	if r.touch_car(target,delta,heading,best_axis,right) and not r.recovery:
		var side=signf(delta.dot(right))
		var clearance=Spec.side_span(heading,best_axis,r.model,target.model)
		pos-=right*side*maxf(0.,clearance-(target.pos-pos).dot(right)*side)
		return false
	var fraction=maxf(0.,best-.001)
	pos=before.lerp(pos,fraction)
	r.trim_travel(dz*(1.-fraction))
	if r.recovery or (target.pos-target.before).dot(delta)<0.:
		target.pos=target.before.lerp(target.pos,fraction)
		target.orbit=angle(target.pos)
	return true
