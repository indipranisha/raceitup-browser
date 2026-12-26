extends RefCounted
const S=preload("shapes.gd")
const C=preload("coachwork.gd")
const FLAVOURS=["#de2254","#ff7635","#ffc446","#30c9a7","#2794c9","#9644bb"]
var alloy=S.paint("#b5bbbf",.29,.77)
var brass=S.paint("#d99b56",.29,.67)
var fascia=S.paint("#272635",.38,.48)
var strip=S.paint("#ffe2a4",.31,.2,1.12)
var glazing=ShaderMaterial.new()
var turf
var sugar=[]
var spiral
var portal
var envelope
var rotor
var gondolas=[]
var blossom

# Join adjacent rows of an indexed, smooth surface with a duplicated UV seam.
static func join_row(st,row,segments):
	if row==0: return
	var first=(row-1)*(segments+1)
	for i in segments:
		var a=first+i
		var b=a+segments+1
		for v in [a,a+1,b,b,a+1,b+1]: st.add_index(v)

# Round rope with tapered ends, wound around a progressively wider centreline.
func coil():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 161:
		var u=i/160.
		var a=u*TAU*3.75
		var radial=Vector3(cos(a),sin(a),0)
		var r=.089+1.48*u
		var centre=radial*r
		var outward=(radial*r-Vector3(-sin(a),cos(a),0)*.063).normalized()
		var width=.205*smoothstep(-.001,.012,minf(u,1.-u))
		for j in 13:
			var t=j*TAU/12
			var n=outward*cos(t)+Vector3.BACK*sin(t)
			st.set_uv(Vector2(8.5*u*u+u,j/12.))
			st.set_normal(n)
			st.add_vertex(centre+n*width)
		join_row(st,i,12)
	return st.commit()

# Elliptical aluminium sections, separated by fine brass reveals and edge lights.
func arch():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band in 10:
		var light=band in [0,9]
		var rim=band in [1,8]
		var radius=[9.09,9.21,9.46,9.82,10.18,10.54,10.90,11.26,11.51,11.63][band]
		var w=.05 if light else (.072 if rim else .18)
		var depth=.55 if light else (.49 if rim else .46)
		var tint=Color("#ffdfa5") if light else (Color("#e2b272") if rim else Color(FLAVOURS[7-band]))
		for i in 81:
			var a=i*PI/80.
			var radial=Vector3(cos(a),sin(a),0)
			for j in 13:
				var t=j*TAU/12
				st.set_color(tint)
				st.set_normal((radial*cos(t)/w+Vector3.BACK*sin(t)/depth).normalized())
				st.add_vertex(radial*(radius+w*cos(t))+Vector3.BACK*depth*sin(t))
			if i: join_row(st,band*81+i,12)
	return st.commit()

# Stitched vertical gores with a narrow mouth above the basket.
func balloon():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 25:
		var t=i/24.
		var radius=.7*(1.-t)+4.05*pow(sin(PI*t),.79)*(.71+.54*t)
		for j in 81:
			var a=j*TAU/80
			var seam=cos(j*PI/5.)
			var radial=Vector3(sin(a),0,cos(a))
			var color=Color(FLAVOURS[int(j/5.)%6]) if j%10<5 else Color("#fff0cd")
			if i in [3,4,20,21]: color=Color("#d44246")
			st.set_color(color.darkened(.16*(1.-absf(seam))))
			st.set_normal((radial*sin(t*PI)+Vector3.DOWN*cos(t*PI)).normalized())
			st.add_vertex(radial*radius*(1.-.043*seam*seam)+Vector3.UP*(10*t-5))
		join_row(st,i,80)
	return st.commit()

func prepare(land):
	if spiral: return
	glazing.shader=preload("patisserie.gdshader")
	glazing.set_shader_parameter("skyline",preload("res://assets/nature/alps_field.hdr"))
	turf=land.ground.duplicate()
	turf.cull_mode=BaseMaterial3D.CULL_DISABLED
	turf.albedo_color=Color("#628046")
	spiral=coil()
	portal=arch()
	envelope=balloon()
	blossom=land.branches.duplicate()
	blossom.set_shader_parameter("blossom",true)
	for color in FLAVOURS:
		var m=ShaderMaterial.new()
		m.shader=preload("confection.gdshader")
		m.set_shader_parameter("flavour",Color(color))
		m.set_shader_parameter("grain",preload("res://assets/nature/grey_plaster.jpg"))
		sugar.append(m)

func gateway(o,stone):
	var finish=S.paint("#ffffff",.29,.46,.13)
	finish.vertex_color_use_as_albedo=true
	finish.emission=Color("#66402b")
	S.add(o,portal,Vector3.ZERO,finish)
	for side in [-1,1]:
		var p=Vector3(10.36*side,0,0)
		S.box(o,p+Vector3.UP*.55,Vector3(3.12,1.34,1.74),stone)
		S.box(o,p+Vector3.UP*1.2,Vector3(3.16,.14,1.8),brass)
		for i in 7:
			S.box(o,p+Vector3((i-3)*.4,.59,.88),Vector3(.22,.64,.04),fascia)
			S.box(o,p+Vector3((i-3)*.4,.59,.91),Vector3(.057,.54,.03),strip)
	for i in 39:
		var a=(i+1)*PI/40
		var p=Vector3(cos(a),sin(a),0)*9.18
		S.cyl(o,p+Vector3.BACK*.54,.092,.064,strip,-1,8,Vector3(PI/2,0,0))

func pop(o,p,h,flavour,side):
	S.cyl(o,p+Vector3.UP*h*.5,.081,h,alloy)
	S.cyl(o,p+Vector3.UP*.58,.25,1.34,fascia,.17)
	for height in [1.2,h-1.7]:
		S.cyl(o,p+Vector3.UP*height,.148,.16,brass)
	var n=S.add(o,spiral,p+Vector3.UP*h,sugar[flavour],Vector3(0,-side*.52,flavour*1.43))
	n.set_meta("keep",true)

# A tiered patisserie with fluted copper cladding and recessed glass galleries.
func pavilion(o,p,accent,stone):
	S.cyl(o,p+Vector3.UP*.6,5.55,1.55,stone,-1,40)
	for step in 4:
		S.cyl(o,p+Vector3.UP*(.08+step*.32),6.68-step*.32,.34,stone,-1,48)
		S.cyl(o,p+Vector3.UP*(.23+step*.32),6.69-step*.32,.037,brass,-1,48)
	for floor_id in 2:
		var centre=p+Vector3.UP*(1.4+3.5*floor_id)
		var r=5.32-floor_id*.56
		S.cyl(o,centre+Vector3.UP*1.5,r,3.32,glazing,-1,48)
		for i in 32:
			var a=i*TAU/32
			var dir=Vector3(sin(a),0,cos(a))
			S.box(o,centre+dir*r+Vector3.UP*1.5,Vector3(.10,3.2,.12),brass,Vector3(0,a,0))
			S.box(o,centre+dir*(r+.50)+Vector3.UP*3.41,Vector3(.19,.73,.49),accent,Vector3(0,a,0))
		S.cyl(o,centre+Vector3.UP*3.4,r+.66,.74,stone,-1,48)
		S.cyl(o,centre+Vector3.UP*2.99,r+.65,.09,strip,-1,48)
		S.cyl(o,centre+Vector3.UP*3.83,r+.75,.16,brass,-1,48)
		S.cyl(o,centre+Vector3.UP*.42,r+.013,.086,alloy,-1,48)
	S.cyl(o,p+Vector3.UP*9.35,4.91,1.6,accent,3.15,48)
	S.cyl(o,p+Vector3.UP*10.21,3.24,.15,brass,-1,40)
	S.cyl(o,p+Vector3.UP*10.57,2.75,.64,glazing,-1,40)
	S.cyl(o,p+Vector3.UP*11.32,2.98,.91,accent,.25,40)
	S.cyl(o,p+Vector3.UP*12.46,.092,1.68,brass)

# A recessed verge of flowering shrubs. The small detail mesh fades out of
# the draw list before the distant sections; the rail itself stays visible.
func flowerbed(o,side,rng):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 175:
		var z=rng.randf_range(-10.,10.)
		var p=Vector3(side*rng.randf_range(8.72,9.57),.33+.13*sin(z)+rng.randf_range(-.18,.18),z)
		var leaf=Color("#234225").lerp(Color("#578136"),rng.randf())
		for j in 4:
			var v=Vector3(cos(j*2.4),0,sin(j*2.4))
			var tip=p+v*.25+Vector3.UP*rng.randf_range(.14,.43)
			var edge=v.cross(Vector3.UP)*.18
			st.set_color(leaf)
			S.quad(st,p-Vector3.UP*.52,p+edge,tip,p-edge,(v+Vector3.UP).normalized())
			if j==0:
				st.set_color(Color(["#ff5790","#fff5d2","#fc913f"][int(absf(z)*.64)%3]))
				for k in 3:
					var u=Vector3(cos(k*PI/3),0,sin(k*PI/3))*.083
					var w=u.cross(Vector3.UP)*.62
					S.quad(st,tip-u,tip+w+Vector3.UP*.045,tip+u,tip-w+Vector3.UP*.045,Vector3.UP)
	var m=S.paint("#eee9db",.83)
	m.vertex_color_use_as_albedo=true
	var hedge=S.add(o,st.commit(),Vector3.ZERO,m)
	hedge.set_meta("keep",true)
	hedge.visibility_range_end=63
	hedge.visibility_range_end_margin=6

# The observation wheel is built once per 560 m loop, outside the driving area.
func wheel(o):
	var frame=Node3D.new()
	o.add_child(frame)
	frame.position=Vector3(32,24.5,0)
	rotor=Node3D.new()
	frame.add_child(rotor)
	gondolas.clear()
	frame.rotation.y=-.49
	for side in [-1,1]:
		var hub=Vector3(0,0,side*2.)
		for x in [-1,1]:
			C.line(frame,hub,Vector3(x*9,-26,side*3),.51,alloy)
		C.ring(frame,hub,17.8,18.24,alloy,Vector3(PI/2,0,0))
		C.ring(frame,hub,16.7,16.89,strip,Vector3(PI/2,0,0))
		S.cyl(frame,hub,2.1,.78,brass,-1,32,Vector3(PI/2,0,0))
	# Instance upright gondolas separately from the rotating truss.
	var pod=Node3D.new()
	var enamel=S.paint("#fffafa",.29,.33,.09)
	enamel.vertex_color_use_as_albedo=true
	S.cyl(pod,Vector3.DOWN*1.34,1.21,1.62,glazing,-1,12)
	S.cyl(pod,Vector3.DOWN*2.2,1.,.68,enamel,1.28,12)
	S.cyl(pod,Vector3.DOWN*.46,1.33,.58,enamel,.77,12)
	S.cyl(pod,Vector3.DOWN*.77,1.26,.079,strip,-1,12)
	S.batch(pod)
	for part in pod.get_children():
		var seats=MultiMesh.new()
		seats.transform_format=MultiMesh.TRANSFORM_3D
		seats.use_colors=true
		seats.mesh=part.mesh
		seats.instance_count=24
		for i in 24: seats.set_instance_color(i,Color(FLAVOURS[i%6]))
		var row=MultiMeshInstance3D.new()
		row.multimesh=seats
		row.material_override=part.material_override
		frame.add_child(row)
		row.transform=part.transform
		gondolas.append(seats)
	pod.free()
	for i in 24:
		var a=TAU*i/24
		var arm=Vector3(sin(a),cos(a),0)
		var p=arm*18.
		for z in [-2,2]:
			C.line(rotor,Vector3(0,0,z),p+Vector3(0,0,z),.064,alloy)
			C.line(rotor,arm*16.8+Vector3(0,0,z),p+Vector3(0,0,z),.10,brass)
		C.line(rotor,p+Vector3.FORWARD*2,p+Vector3.BACK*2,.13,alloy)
	S.batch(rotor)
	S.batch(frame)

func animate(time):
	if not is_instance_valid(rotor) or not rotor.is_visible_in_tree(): return
	rotor.rotation.z=time*TAU/75.
	for i in 24:
		var a=TAU*i/24-rotor.rotation.z
		var pose=Transform3D(Basis.IDENTITY,Vector3(sin(a),cos(a),0)*18.)
		for seats in gondolas: seats.set_instance_transform(i,pose)

# Join with equal height and slope at both ends so shuffled sections meet.
func bank(o,side,phase,grass):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 13:
		var z=i/12.
		for j in 13:
			var x=j/12.
			var h=smoothstep(0.,.85,x)*(8.+sin(phase+x*8.)*pow(sin(z*PI),2)*3.)
			st.set_normal(Vector3(-side*.46,1,0).normalized())
			st.set_uv(Vector2(x,z))
			st.add_vertex(Vector3(side*(22+x*27),h-.22,z*20.-10.))
		join_row(st,i,12)
	# Positive and negative verges have opposite winding.
	var n=S.add(o,st.commit(),Vector3.ZERO,grass)
	n.set_meta("keep",true)

func build(o,index,land):
	prepare(land)
	var rng=RandomNumberGenerator.new()
	rng.seed=5321+index
	var stone=land.surface("gravel_concrete",3.)
	var gate=index%6==1
	if gate: gateway(o,stone)
	if index==5: wheel(o)
	for side in [-1,1]:
		land.roadbed(o,side,false)
		flowerbed(o,side,rng)
		var phase=posmod(index*3+side,7)
		bank(o,side,phase,turf)
		for j in 4:
			var x=rng.randf_range(23.,32.)
			land.fir(o,Vector3(x*side,(x-23.)*.22-.1,5*j-7),rng,false)
		var flavor=posmod(index+side*2,6)
		var accent=S.paint(FLAVOURS[flavor],.36,.22)
		# Flush concrete sill, reflectors and team-colour race barriers.
		S.box(o,Vector3(side*8.24,.16,0),Vector3(.42,.5,20),stone)
		for i in 5:
			S.box(o,Vector3(side*8.021,.24,i*4-8),Vector3(.028,.20,3.96),accent if i%2 else brass)
		land.prop(o,"shrub_04",Vector3(side*11.1,-.07,-7),4.4+sin(phase),index)
		if phase in [2,4,6]:
			pavilion(o,Vector3(side*18.9,0,-1),accent,land.surface("grey_plaster",3.))
		else:
			for j in 5:
				var p=Vector3(side*rng.randf_range(13.,20.),0,4*j-8)
				land.orchard(o,p,rng,false,blossom if (index+j)%3==0 else land.branches)
		if not gate and phase!=5:
			pop(o,Vector3(side*10.45,0,-3),4.3+phase*.39,flavor,side)
		if index%5==0 and side==(-1 if index%2 else 1):
			var b=Vector3(side*(23+phase*3),19+phase*2,0)
			var fabric=S.paint("#fff9ea",.84)
			fabric.vertex_color_use_as_albedo=true
			S.add(o,envelope,b,fabric)
			S.box(o,b-Vector3.UP*6.9,Vector3(1.37,.88,1.37),land.surface("dark_wood",2.))
			for x in [-1,1]:
				for z in [-1,1]:
					C.line(o,b+Vector3(x*.56,-6.55,z*.56),b+Vector3(x*.94,-4.35,z*.94),.037,fascia)
	S.batch(o)
