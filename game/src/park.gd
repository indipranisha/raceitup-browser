extends RefCounted
# Car World. All rides and displays stay outside the road or well overhead.
const S=preload("shapes.gd")
const C=preload("coachwork.gd")
const Car=preload("car.gd")
const FACE=Vector3(PI/2,0,0)
var tyre=S.paint("#181b23",.64)
var tread=S.paint("#252934",.57)
var red=S.paint("#ed2713",.27,.24)
var blue=S.paint("#0576bd",.29,.3)
var gold=S.paint("#ffab19",.3,.23)
var ice=S.paint("#45dbff",.21,.22,1.3)
var displays=[]
var trains=[]
var rims=[]
var circuit=Curve3D.new()

func animate(time,quality):
	for exhibit in displays:
		if not exhibit.is_visible_in_tree(): continue
		exhibit.rotation.y=time*TAU/18.
		exhibit.near_wheels(absf(exhibit.global_position.z),quality)
	for rim in rims: rim.rotation.z=time*TAU/30.
	for train in trains:
		if not train.is_visible_in_tree(): continue
		for car in train.get_children():
			# Space the train in metres even through the tight end turns.
			var length=circuit.get_baked_length()
			var travel=time*length/15.-car.get_index()*4.2
			var nose=circuit.sample_baked(fposmod(travel+.81,length),true)
			var tail=circuit.sample_baked(fposmod(travel-.81,length),true)
			var forward=(nose-tail).normalized()
			var axle=Basis.looking_at(forward,Vector3.UP)
			car.transform=Transform3D(axle.scaled(Vector3.ONE*.64),(nose+tail)*.5+axle.y*.164)

func gateway(o,d):
	# Rounded shoulder and recessed sidewall, with a staggered tread over the arch.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 97:
		var a=j*PI/96.
		var v=Vector3(cos(a),sin(a),0)
		for k in 33:
			var b=k*TAU/32.
			var x=cos(b)
			var z=sin(b)
			var normal=(v*x*x*x+Vector3.BACK*z*z*z).normalized()
			st.set_normal(normal)
			st.add_vertex(v*(10.55+1.48*signf(x)*sqrt(absf(x)))+Vector3.BACK*(1.97*signf(z)*sqrt(absf(z))))
		preload("candy.gd").join_row(st,j,32)
	S.add(o,st.commit(),Vector3.ZERO,tyre)
	for j in 48:
		var a=(j+.5)*PI/48.
		for side in [-1,1]:
			S.box(o,Vector3(11.99*cos(a),11.99*sin(a),side*.79),Vector3(.2,.63,1.45),tread,Vector3(side*.2,0,a))
	for z in [-1.96,1.96]:
		for r in [9.67,11.43]:
			C.ring(o,Vector3.BACK*z,r-.072,r+.072,ice if r<10 else red,FACE)
	for s in [-1,1]:
		S.box(o,Vector3(s*10.56,.77,0),Vector3(3.93,1.74,4.67),d.stone)
		S.box(o,Vector3(s*10.56,1.68,0),Vector3(3.95,.18,4.68),gold)
		for i in 5:
			for j in 5:
				S.box(o,Vector3(s*(9.14+.44*i),2.57+.44*j,2.),Vector3(.44,.44,.11),tyre if (i+j)%2 else d.ivory)
	# Raised letters read in both driving directions.
	for side in [-1,1]:
		var face=d.pivot(o,Vector3(0,10.56,side*2.12))
		if side<0: face.rotation.y=PI
		S.box(face,Vector3.ZERO,Vector3(14.39,2.59,.34),red)
		for s in [-1,1]:
			S.box(face,Vector3(0,s*1.26,.16),Vector3(14.44,.107,.08),d.ribbon)
			for k in 3:
				S.box(face,Vector3(s*(7.37+.42*k),0,0),Vector3(.23,2.58,.31),gold,Vector3(0,0,-.33*s))
		S.label3(face,"CAR WORLD",Vector3(0,0,.205),2.08,Vector3.ZERO,"#fff4cc")
		S.batch(face)

# Closed elevated raceway. The centreline, ties and individual car poses
# share one parametric path, so the cars follow both crests without jumping.
func rail(a):
	return Vector3(32.*sin(a),14.2+5.6*sin(3.*a+.26)+2.*cos(a),7.3*cos(a))

func coaster(o,d):
	if not circuit.point_count:
		for j in 577: circuit.add_point(rail(j*TAU/576.))
	for j in 144:
		var a=j*TAU/144.
		var p=rail(a)
		var q=rail(a+TAU/144.)
		var side=Vector3(cos(a)*32.,0,-sin(a)*7.3).normalized().cross(Vector3.UP)*1.04
		var b=a+TAU/144.
		var next=Vector3(cos(b)*32.,0,-sin(b)*7.3).normalized().cross(Vector3.UP)*1.04
		C.line(o,p-side,p+side,.11,d.iron)
		C.line(o,p-Vector3.UP*.67,q-Vector3.UP*.67,.24,red)
		for s in [-1,1]:
			C.line(o,p+side*s,q+next*s,.124,gold)
			C.line(o,p+side*s,q-Vector3.UP*.67,.058,red)
		if j%8==0 and absf(p.x)>10.4:
			C.line(o,Vector3(p.x,-.4,p.z),p-Vector3.UP*.67,.42,blue,12)
			S.cyl(o,Vector3(p.x,.27,p.z),.86,1.22,d.stone)
			for s in [-1,1]: C.line(o,p-Vector3.UP*3.,p+s*side,.17,blue)
	var train=d.pivot(o,Vector3.ZERO)
	trains.append(train)
	for i in 4:
		var car=Car.new()
		train.add_child(car)
		var design=Car.design(0)
		design.body=["#ff3020","#ffbf0d","#0097e1","#f75516"][i]
		car.build(design,true)
		car.scale=Vector3.ONE*.64

func display(o,side,model,d):
	var p=Vector3(side*16.,0,0)
	for k in 4:
		S.cyl(o,p+Vector3.UP*(.42+k*.61),5.36-k*.33,.72,d.iron if k%2==0 else d.stone,-1,40)
		C.ring(o,p+Vector3.UP*(.71+k*.61),5.31-k*.33,5.47-k*.33,ice if k%2 else gold)
	var car=Car.new()
	o.add_child(car)
	car.build(Car.design(model),true)
	car.position=p+Vector3.UP*2.64
	car.scale=Vector3.ONE*1.43
	displays.append(car)
	for z in [-5.8,5.8]:
		var foot=p+Vector3(side*2.5,0,z)
		S.cyl(o,foot+Vector3.UP*5.2,.2,10.7,d.iron,.12)
		S.box(o,foot+Vector3.UP*9.7,Vector3(.42,1.34,2.84),d.iron)
		for j in 4:
			S.box(o,foot+Vector3(-side*.22,9.7,j*.67-1.),Vector3(.14,.98,.48),d.ribbon)

func pit(o,side,d,accent):
	var p=Vector3(side*18.4,0,0)
	d.windows(o,p+Vector3.UP*4.64,Vector3(12.,9.3,19.64),"#587287",true)
	for y in [3.2,6.24,9.44]:
		S.box(o,p+Vector3.UP*y,Vector3(14.14,.41,19.92),accent)
		S.box(o,p+Vector3(-side*7.,y-.19,0),Vector3(.24,.11,19.86),ice)
	for j in 6:
		var bay=p+Vector3(-side*6.43,0,j*3.26-8.15)
		S.box(o,bay+Vector3.UP*1.51,Vector3(.69,3.02,3.18),d.iron)
		for k in 6: S.box(o,bay+Vector3(-side*.36,k*.37+.28,0),Vector3(.13,.33,2.94),d.zinc)
		S.box(o,bay+Vector3(-side*.37,2.69,0),Vector3(.17,.47,2.98),accent)
		S.label3(o,"%02d"%(j+1),bay+Vector3(-side*.47,2.69,0),.43,Vector3(0,-side*PI/2,0)).visibility_range_end=46
		C.line(o,bay+Vector3(-side*.47,3.,0),bay+Vector3(-side*1.64,11.38,0),.124,d.zinc)
	S.box(o,p+Vector3(-side*2.,11.06,0),Vector3(14.5,.32,19.94),d.ivory,Vector3(0,0,-side*.074))

func stand(o,side,d,accent):
	var p=Vector3(side*12.,0,0)
	for i in 9:
		var step=p+Vector3(side*i*1.18,.81+i*.65,0)
		S.box(o,step-Vector3.UP*.69,Vector3(1.24,1.39,19.88),d.stone)
		for j in 12:
			var chair=step+Vector3(0,.32,j*1.59-8.74)
			var color=d.ivory if (j+2*i)%7<2 else accent
			S.box(o,chair,Vector3(.67,.16,1.44),color)
			S.box(o,chair+Vector3(side*.34,.29,0),Vector3(.13,.59,1.45),color,Vector3(0,0,-side*.18))
	for z in [-8.,0.,8.]:
		var foot=p+Vector3(side*11,0,z)
		C.line(o,foot,foot+Vector3.UP*14.3,.23,d.iron)
		C.line(o,foot+Vector3.UP*14.,foot+Vector3(-side*12,11.94,0),.085,d.zinc)
		C.line(o,foot+Vector3.UP*10.,foot+Vector3(-side*12,11.52,0),.22,d.zinc)
	S.box(o,p+Vector3(side*5,10.77,0),Vector3(12.65,.32,19.97),d.ivory,Vector3(0,0,-side*.13))
	S.box(o,p+Vector3(-side*1.24,11.56,0),Vector3(.22,.68,19.95),accent)
	S.box(o,p+Vector3(-side*1.35,11.32,0),Vector3(.14,.073,19.92),d.ribbon)

func wheel(o,side,d):
	var centre=Vector3(side*24.,14.5,0)
	for s in [-1,1]: C.line(o,centre+Vector3.FORWARD,centre+Vector3(s*6,-15,-2),.57,d.zinc)
	var frame=d.pivot(o,centre)
	frame.rotation.y=-side*.55
	var rim=d.pivot(frame,Vector3.ZERO)
	rims.append(rim)
	C.ring(rim,Vector3.ZERO,9.32,13.,tyre,FACE)
	C.ring(rim,Vector3.BACK*1.42,10.1,10.4,ice,FACE)
	C.ring(rim,Vector3.ZERO,8.2,9.57,d.zinc,FACE)
	for j in 10:
		var a=j*TAU/10.
		var dir=Vector3(sin(a),cos(a),0)
		S.box(rim,dir*4.68,Vector3(.86,7.93,.56),d.zinc,Vector3(0,0,-a))
		C.line(rim,dir*2.,dir.rotated(Vector3.BACK,.23)*8.67,.176,gold)
	S.cyl(rim,Vector3.ZERO,1.84,2.84,red,-1,32,FACE)
	S.cyl(rim,Vector3.BACK*1.52,1.36,.29,d.zinc,-1,32,FACE)
	S.batch(rim)

func build(o,i,d):
	var gate=i in [2,16]
	if gate: gateway(o,d)
	if i in [5,20]:
		coaster(o,d)
	for side in [-1,1]:
		var accent=red if side==1 else blue
		S.box(o,Vector3(8.45*side,.33,0),Vector3(.72,.87,20.),d.stone)
		S.box(o,Vector3(8.09*side,.72,0),Vector3(.06,.1,20.),ice)
		for j in 10:
			S.box(o,Vector3(side*8.08,.34,j*2.-9.),Vector3(.065,.55,1.98),accent if j%2 else d.ivory)
		if gate or i in [5,20]: continue
		var sector=posmod(i+side*2,10)
		match sector:
			0,1: stand(o,side,d,accent)
			2,3: pit(o,side,d,accent)
			4: display(o,side,5 if side==1 else 6,d)
			6: wheel(o,side,d)
			_:
				d.flower.flowerbed(o,side,d.rng)
				for j in 3:
					d.tree(o,Vector3(side*16,0,j*6.-6.),3)
				for j in 2:
					var p=Vector3(side*10.96,0,j*10.-5.)
					S.cyl(o,p+Vector3.UP*4.,.084,8.,d.zinc)
					S.box(o,p+Vector3(side*.82,5.54,0),Vector3(1.59,4.71,.12),accent)
					for k in 3:
						S.box(o,p+Vector3(side*.82,3.71+.58*k,0),Vector3(1.64,.21,.14),d.ivory,Vector3(0,0,-side*.3))
					for x in 4:
						for y in 3:
							S.box(o,p+Vector3(side*(.22+x*.4),6.91+y*.4,0),Vector3(.4,.4,.15),tyre if (x+y)%2 else d.ivory)
