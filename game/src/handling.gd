extends RefCounted
# Road-relative bicycle model. Distances in metres, forces in N, angles in radians.
# The road follows its centreline automatically. Input steers relative to it.
const Spec=preload("vehicle_spec.gd")
const G=9.81
const DT=1./60.
# Tuned game values in vehicle_spec order, not manufacturer specifications.
const MASS=[1120.,1750.,2150.,1440.,1940.,1260.,815.,1280.,1510.]
const CG=[.49,.64,.72,.51,.66,.36,.28,.48,.61]
# Wheel force in N at Champion before gearing and RPM modulation.
const FORCE=[9956.,15244.,18347.,12800.,16555.,12208.,8259.,11378.,13288.]
const GEARS=[1.065,1.045,1.035,1.025,1.015,1.01]
const ELEVATION=[.24,1.6,2.9,.52,3.4,0.,1.65,1.23]
const ASPHALT=0
const GRAVEL=1
const GRASS=2
const SAND=3
const GRIP=[1.,.78,.68,.61]
var id
var mass
var inertia
var wheelbase
var track
var wheels:Array[Wheel]=[] # Left front, left rear, right front, right rear
var grip=1.
var wet=0.
var grade=0.
var camber=0.
var curvature=0.
var slip=0.
var spin=0.
var understeer=0.
var oversteer=0.
var steer_angle=0.
var yaw_rate=0.
var lateral=0.
var pitch=0.
var roll=0.
var heave=0.
var kick=0.
var yaw=0.
var yaw_speed=0.
var dents=PackedVector4Array()
var revision=0
var sampled=false

class Wheel:
	var x:float
	var z:float
	var compression=0.
	var rate=0.
	var load=.25
	var angle=0.
	var surface=0
	var friction=1.
	var bump=0.
	func _init(side,depth):
		x=side
		z=depth

func _init(model):
	id=model
	mass=MASS[id]
	inertia=mass*(Spec.LENGTH[id]**2+Spec.WIDTH[id]**2)/3.
	var a=Spec.AXLES[id]
	wheelbase=(a.y-a.x)*Spec.LENGTH[id]
	track=2.*(Spec.WIDTH[id]-(.147 if id>=5 else .18))
	for side in [-.5,.5]:
		for axle in [a.x,a.y]:
			wheels.append(Wheel.new(side*track,axle*Spec.LENGTH[id]))
	dents.resize(4)

func repair():
	dents.fill(Vector4.ZERO)
	revision+=1
	for w in wheels:
		w.rate=0.
		w.compression=0.
		w.load=.25
		w.angle=0.
	heave=0.
	pitch=0.
	roll=0.
	stop()

func stop():
	kick=0.
	yaw=0.
	yaw_speed=0.
	yaw_rate=0.
	steer_angle=0.
	spin=0.
	lateral=0.
	slip=0.
	understeer=0.
	oversteer=0.

# Four persistent contact regions, updated only on actual health loss.
func dent(side,depth,amount):
	var flank=absf(side)>.5
	var index=(0 if side<0 else 1) if flank else (2 if depth<0 else 3)
	var strength=minf(.115,dents[index].w+.019+amount*.0016)
	var x=side*Spec.WIDTH[id] if flank else clampf(side,-.5,.5)
	dents[index]=Vector4(x,minf(.57,Spec.HEIGHT[id]*.39),depth,strength)
	revision+=1

static func curve_rate(s,route):
	return -sin(s/58.)*(6.+route*1.7)/(58.*58.)-sin(s/103.)*9./(103.*103.)

static func crossfall(s,route):
	return clampf(-curve_rate(s,route)*3.8,-.009,.009)

# Same metre coordinates and patch centres as road.gdshader.
func sample(r):
	var s=r.distance
	var offset=r.x
	var along=1.
	var across=0.
	var half=7.1
	if r.tour:
		var t=r.tour
		var radius=t.pos.length()
		var a=t.angle(t.pos)
		var ring=t.lane(t.pos)
		var road=a
		offset=radius-ring
		s=fposmod(a+t.STEP*.5,t.STEP)*ring
		var face=t.facing(t.yaw)
		grade=(t.rise(t.pos+face)-t.rise(t.pos-face))*.5
		curvature=-1./ring
		camber=.009
		if absf(offset)>8.15:
			var link=t.connector(t.pos)
			offset=t.pos.dot(t.facing(link))
			road=link+PI*.5
			half=5.55
			s=(t.R-radius)
			camber=0.
			curvature=0.
		along=cos(t.yaw-road)
		across=-sin(t.yaw-road)
		curvature*=along
		camber*=along
	else:
		grade=cos(s/48.)*ELEVATION[r.route]/48.
		curvature=curve_rate(s,r.route)
		camber=clampf(-curvature*3.8,-.009,.009)
	var total=0.
	var shoulder=SAND if r.route==0 else (GRASS if r.route in [1,2] else GRAVEL)
	var wet_route=r.route>=2 and r.route<=5
	wet=0.
	for w in wheels:
		var x=offset+w.x*along-w.z*across
		var z=s-w.z*along-w.x*across
		var edge=absf(x)-half
		w.surface=shoulder if edge>0. else ASPHALT
		var patch=fposmod(z,200.)
		var damp=0.
		if wet_route:
			damp=1.-smoothstep(12.,20.,absf(patch-104.))
		wet+=damp*.25
		w.friction=GRIP[w.surface]*(1.-.24*damp)
		var hollow=Vector2((x+4.54)*1.85,(patch-62.)*.94)
		w.bump=-.046*(1.-smoothstep(.06,1.,hollow.length_squared()))
		w.bump+=.024*(1.-smoothstep(.05,.75,absf(patch-146.)))
		if edge>.35: w.bump+=.034+.009*sin(z*PI)
		elif edge>0.: w.bump+=.012*sin(z*5.+x)
		total+=w.friction*clampf(w.load,.06,.46)
	grip=clampf(total,.52,1.)
	sampled=true

func drive(r,desired,safe,brake):
	sample(r)
	var v=r.base
	var gear=clampi(r.gear-1,0,5)
	# Broad torque peak with a short torque dip while the next gear engages.
	var torque=1.025-.115*((r.rpm-3750.)/3350.)**2
	var ratio=GEARS[gear]*(.88 if r.shift_ticks>6 and gear>0 else 1.)
	# Equal thrust per kg in computer races. Mass still governs impacts
	# and load transfer. Solo cars retain their original engine tuning.
	var force=mass*(32./3.6) if r.entrant>=0 else FORCE[id]
	var thrust=force*(r.ACCEL_KMH_S[r.level]/32.)*ratio*torque
	var demand=thrust/mass
	var traction=G*grip*(1.03-.075*absf(slip))
	var braking=brake or r.braking or (safe and desired<v) or v<0.
	var power=desired>v and not braking
	spin=lerpf(spin,clampf((demand-traction)/G+.03*r.boost_power,0.,.25) if power else 0.,.21)
	var rate=minf(demand,traction)*3.6
	if braking:
		rate=(78. if brake else 48.)*grip
	elif not desired:
		rate=10.
	# The throttle governor still honours the chosen cap, even downhill.
	var gravity=G*grade*3.6
	if v!=desired: rate=maxf(1.,rate-gravity*signf(desired-v))
	return move_toward(v,desired,rate*DT)

func steer(r,turn):
	var v=absf(r.speed)/3.6
	var sign_v=signf(r.speed)
	var speed_factor=clampf(v/4.,0.,1.)
	# The lock reduces with speed. Inner and outer wheels trace distinct radii.
	var lock=clampf(.54/(1.+.005*v*v),.032,.54)
	steer_angle=r.steer*lock
	var k=tan(steer_angle)/wheelbase
	for w in wheels:
		if w.z<0.: w.angle=atan(wheelbase*k/(1.-k*w.x))
	var requested=v*k
	var ax=clampf((r.base-r.previous_base)/(3.6*DT),-G,G)
	var bend=v*v*curvature+G*camber
	var demand=requested*v+.16*bend
	var reserve=grip*G*sqrt(maxf(.36,1.-.006*ax*ax))
	var front=reserve*clampf(1.-ax*CG[id]/(wheelbase*G),.7,1.2)
	var rear=reserve*clampf(1.+ax*CG[id]/(wheelbase*G)-spin,.65,1.2)
	var excess=maxf(0.,absf(demand)/front-1.)
	understeer=lerpf(understeer,minf(.29,excess*.13),.20)
	oversteer=lerpf(oversteer,clampf((front/rear-1.)*.32*absf(r.steer)*v/15.,0.,.17),.18)
	# The raised outside edge supports the turn. Loose or wet surfaces
	# still widen the path at full steering lock, even at the slip limit.
	var support=-signf(requested)*camber*speed_factor*2.
	var response=(1.-understeer+oversteer+support)*(1.-.29*(1.-grip))
	yaw_rate=requested*response*sign_v
	slip=lerpf(slip,clampf((demand-clampf(demand,-rear,front))/G,-1.,1.),.22)
	# Guided lane changes use a short look-ahead arc, capped for little hands.
	var max_side=3.9+absf(r.speed)*.028
	var arc=yaw_rate*2.7/(maxf(.1,v)*tan(lock))
	var command=clampf(arc,-1.14,1.14)*speed_factor*max_side
	if not turn and not r.opts.assist: command=0.
	lateral=command+kick
	var ay=clampf((yaw_rate*v+.32*bend),-reserve,reserve)
	suspend(ax,ay)
	yaw_speed+=(-yaw*92.-yaw_speed*15.)*DT
	yaw=clampf(yaw+yaw_speed*DT,-.135,.135)
	kick=move_toward(kick,0.,DT*8.)
	return clampf(command/max_side,-1.,1.)

func suspend(ax,ay):
	var fore=clampf(ax*CG[id]/(G*wheelbase),-.24,.24)
	var side=clampf(ay*CG[id]/(G*track),-.31,.31)
	var sum=0.
	var height=0.
	var tilt=0.
	var lean=0.
	for w in wheels:
		var fx=signf(w.x)
		var fz=signf(w.z)
		var load=(.5+fz*fore)*(.5-fx*side)
		var target=clampf(w.bump+.13*(load-.25),-.074,.082)
		var spring=(target-w.compression)*345.-w.rate*(23. if w.rate>0 else 29.)
		w.rate+=spring*DT
		w.compression+=w.rate*DT
		w.load=maxf(.045,load+spring*.004)
		sum+=w.load
		height+=w.compression
		tilt+=w.compression*fz
		lean-=w.compression*fx
	for w in wheels: w.load/=sum
	heave=height*.25
	pitch=tilt/(2.*wheelbase)
	roll=lean/(2.*track)

# A spring returns the heading to the road after an off-centre impulse.
func impulse(side_delta,lever,offset,long_delta):
	kick=clampf(kick+side_delta,-2.35,2.35)
	yaw_speed=clampf(yaw_speed+(lever*side_delta-offset*long_delta)*mass/inertia,-2.1,2.1)
