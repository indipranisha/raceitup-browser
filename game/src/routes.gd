extends RefCounted
# Static architecture is batched with each 20 m road section. Only moving
# exhibits live in separate pivots. Their poses follow simulated world time.
const S=preload("shapes.gd")
const C=preload("coachwork.gd")
const Candy=preload("candy.gd")
const AXIS=Vector3(PI/2,0,0)
const PAINT=["#d54931","#ddb440","#248886","#355797","#ae5071","#699741"]
var iron=S.paint("#2b3944",.32,.54)
var zinc=S.paint("#b5bdc4",.27,.72)
var bronze=S.paint("#ca954b",.32,.62)
var ivory=S.paint("#ede6d7",.62)
var enamel=S.paint("#c43024",.3,.26)
var slate=S.paint("#384958",.6)
var ribbon=S.paint("#ffdd99",.28,.1,1.08)
var glass=[ShaderMaterial.new(),ShaderMaterial.new()]
var slope=ShaderMaterial.new()
var land
var wood
var stone
var lime
var lamp
var map
var park
var beacon
var sails=[]
var cabins=[]
var envelope
var flower=Candy.new()
var trees={}
var flurry
var drifts=[]
var rng=RandomNumberGenerator.new()

func _init(route,scenery,light,sky):
	map=route
	land=scenery
	lamp=light
	wood=land.surface("dark_wood",3.)
	stone=land.surface("gravel_concrete",3.)
	lime=land.surface("grey_plaster",2.)
	for i in 2:
		glass[i].shader=preload("district.gdshader")
		glass[i].set_shader_parameter("curtain",i==1)
		glass[i].set_shader_parameter("stone",lime.albedo_texture)
		glass[i].set_shader_parameter("skyline",sky.get_shader_parameter("panorama"))
	slope.shader=preload("banks.gdshader")
	slope.set_shader_parameter("earth",land.ground.albedo_texture)
	slope.set_shader_parameter("scree",stone.albedo_texture)
	slope.set_shader_parameter("alpine",map==4)
	slope.set_shader_parameter("tint",Color(["#c5b292","#90b454","#608449","#ffffff","#f2f8ff","#ffffff","#ffffff","#749a5a"][map]))
	var soil=ShaderMaterial.new()
	soil.shader=preload("verge.gdshader")
	soil.set_shader_parameter("ground",land.ground.albedo_texture)
	soil.set_shader_parameter("grain",stone.albedo_texture)
	soil.set_shader_parameter("tint",land.ground.albedo_color)
	soil.set_shader_parameter("field",map in [1,2,7])
	soil.set_shader_parameter("snow",map==4)
	land.ground=soil
	if map==3: envelope=flower.balloon()
	if map==4:
		flurry=ShaderMaterial.new()
		flurry.shader=preload("flurry.gdshader")
	if map==7: park=preload("park.gd").new()

func light(day):
	for m in glass: m.set_shader_parameter("daylight",day)
	if flurry: flurry.set_shader_parameter("light",day)
	if beacon: beacon.light_energy=(1.-day)*5.0

func animate(time,reduced,quality):
	if flurry:
		flurry.set_shader_parameter("phase",time)
		for drift in drifts: drift.visible=quality>1 and not reduced
	if reduced: time=0.
	if beacon:
		beacon.rotation.y=-PI*.5+sin(time*TAU/12.)*.74
		beacon.visible=quality>1
	for rotor in sails: rotor.rotation.z=time*TAU/24.
	for car in cabins:
		car.position.x=sin(time*TAU/40.)*car.get_meta("end")
		car.position.y=10.5+.002*car.position.x*car.position.x
	if park: park.animate(time,quality)

func pivot(o,p):
	var node=Node3D.new()
	o.add_child(node)
	node.position=p
	return node

# Every interchangeable bank has a common edge profile and zero longitudinal
# slope at both ends. Place distant trees using exactly the same surface.
func hill(x,z,phase):
	var u=clampf((x-20.)/32.,0.,1.)
	var h=[4.,9.,16.,0.,22.,0.,0.,7.][map]
	var ridge=sin(phase+u*7.)+sin(1.4*phase+u*13.)*.33
	return -.23+smoothstep(0.,1.,u)*h*(1.+.38*ridge*pow(cos(z*PI/20.),2))

func bank(o,side,phase):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 13:
		var z=i*20./12.-10.
		for j in 19:
			var x=20.+j*2.
			var dx=hill(x+.5,z,phase)-hill(x-.5,z,phase)
			var dz=hill(x,z+.5,phase)-hill(x,z-.5,phase)
			var normal=Vector3(-side*dx,1,-dz).normalized()
			st.set_normal(normal)
			st.set_color(Color(1.-normal.y,.62+.25*normal.y+.12*normal.x,0))
			st.set_uv(Vector2(x*.12,i/6.))
			st.add_vertex(Vector3(side*x,hill(x,z,phase),z))
		Candy.join_row(st,i,18)
	S.add(o,st.commit(),Vector3.ZERO,slope).set_meta("keep",true)
	if map in [0,1,7]:
		for j in 3:
			var x=31.+5.*j
			var z=j*6.-6.
			tree(o,Vector3(side*x,hill(x,z,phase)-.43,z),0 if map==0 else 3)
	if map in [2,4]:
		for j in 5:
			var x=rng.randf_range(24.,41.)
			var z=j*4-8.
			tree(o,Vector3(x*side,hill(x,z,phase)-1.,z),map)

# Reuse eight tree crowns per species. Geometry generation is much more
# expensive than transforming the cached surfaces into the section batches.
func tree(o,p,kind):
	var key=kind*8+rng.randi_range(0,7)
	if not trees.has(key):
		var tmp=Node3D.new()
		var seed_rng=RandomNumberGenerator.new()
		seed_rng.seed=4982+key
		match kind:
			0: land.palm(tmp,Vector3.ZERO,seed_rng)
			2,4: land.fir(tmp,Vector3.ZERO,seed_rng,kind==4)
			_: land.orchard(tmp,Vector3.ZERO,seed_rng,kind==1)
		S.batch(tmp)
		trees[key]=[]
		for n in tmp.get_children():
			trees[key].append([n.mesh,n.transform,n.material_override])
		tmp.free()
	var pose=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.85,1.22)),p)
	for part in trees[key]:
		var instance=S.add(o,part[0],Vector3.ZERO,part[2])
		instance.transform=pose*part[1]

func windows(o,p,dimensions,color,urban=false):
	# Batched vertex colours allow many different building finishes in one draw.
	var box=BoxMesh.new()
	box.size=dimensions
	var arrays=box.get_mesh_arrays()
	var palette=PackedColorArray()
	palette.resize(arrays[Mesh.ARRAY_VERTEX].size())
	palette.fill(Color(color))
	arrays[Mesh.ARRAY_COLOR]=palette
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	S.add(o,mesh,p,glass[int(urban)])

func lodge(o,p,side,hue):
	var alpine=map in [2,4]
	var roof=land.surface("snow_02",2.) if map==4 else (slate if alpine else enamel)
	var trim=wood if alpine else ivory
	var wall=wood if alpine else lime
	S.box(o,p+Vector3.UP*.43,Vector3(8.5,1.1,7.5),stone)
	windows(o,p+Vector3.UP*3.32,Vector3(8.,5.94,7.1),"#74432b" if alpine else hue)
	# An extruded triangular gable under two pitched roof planes.
	for s in [-1,1]:
		S.box(o,p+Vector3(s*2.32,7.21,0),Vector3(5.37,.34,8.75),roof,Vector3(0,0,-s*.51))
		for z in [-3.64,3.64]:
			C.line(o,p+Vector3(0,8.46,z),p+Vector3(s*4.64,5.9,z),.16,trim)
		for i in 3:
			S.box(o,p+Vector3(s*3.94,3.37,i*3.43-3.43),Vector3(.22,6.24,.2),trim)
	for i in 9:
		S.box(o,p+Vector3(0,6.36+i*.236,0),Vector3(7.62-i*.84,.25,7.12),wall)
	S.box(o,p+Vector3(1.86,7.7,-1.9),Vector3(.71,3.48,.79),stone)
	S.box(o,p+Vector3(1.86,9.43,-1.9),Vector3(.88,.19,.97),iron)
	S.box(o,p+Vector3(-side*4.72,3.09,0),Vector3(1.57,.17,7.78),trim)
	for i in 21:
		S.box(o,p+Vector3(-side*5.34,3.63,i*.37-3.7),Vector3(.12,1.12,.135),trim)
	S.box(o,p+Vector3(-side*5.36,4.19,0),Vector3(.18,.16,7.83),trim)
	S.box(o,p+Vector3(-side*4.52,2.94,0),Vector3(.16,.065,7.48),ribbon)

func lighthouse(o):
	var p=Vector3(-14.9,0,0)
	for i in 5:
		S.cyl(o,p+Vector3.UP*(1.36+i*2.72),2.26-i*.15,2.72,lime if i%2==0 else enamel,2.11-i*.15,40)
		for s in [-1,1]:
			S.box(o,p+Vector3(0,1.36+i*2.72,s*(2.2-i*.15)),Vector3(.48,1.04,.19),lamp)
	for y in [1.1,12.94,13.58,15.91]:
		S.cyl(o,p+Vector3.UP*y,2.36 if y<14 else 1.66,.27,iron,-1,40)
	S.cyl(o,p+Vector3.UP*14.78,1.28,2.08,lamp,-1,32)
	for i in 24:
		var dir=Vector3(cos(i*TAU/24),0,sin(i*TAU/24))
		S.cyl(o,p+dir*2.26+Vector3.UP*14.18,.042,1.16,iron)
		if i%2==0: S.cyl(o,p+dir*1.31+Vector3.UP*14.78,.076,2.24,iron)
	for y in [14.19,14.71]: C.ring(o,p+Vector3.UP*y,2.2,2.32,iron)
	S.cyl(o,p+Vector3.UP*16.74,1.76,1.45,enamel,.17,36)
	S.cyl(o,p+Vector3.UP*18,.05,1.73,zinc)
	beacon=SpotLight3D.new()
	o.add_child(beacon)
	beacon.position=p+Vector3.UP*14.9
	beacon.spot_angle=11
	beacon.spot_range=78
	beacon.rotation.x=-.24

func sailing(o,p,k):
	var boat=pivot(o,p)
	boat.rotation.y=.48+k*.43
	# Curved hull with inset waterline, stays and a billowed, panelled sail.
	C.loft(boat,[[-.45,.39,-2.4,1.9,.32],[.12,1.1,-3.6,2.93,.85],[.65,1.18,-3.85,3.1,1.1]],ivory)
	C.loft(boat,[[.27,1.15,-3.73,3.03,1.06],[.45,1.185,-3.81,3.08,1.09]],slate)
	S.box(boat,Vector3(0,.86,.83),Vector3(1.48,.56,2.36),ivory)
	S.cyl(boat,Vector3(0,5,0),.066,10,zinc)
	for side in [-1,1]:
		C.line(boat,Vector3(0,9.86,0),Vector3(0,.57,side*2.87),.017,iron)
		for i in 10:
			var st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in 2:
				var v=(i+j)*.1
				for l in 9:
					var u=l/8.
					var point=Vector3(.68*sin(u*PI),1.44+v*8.+u*.29,side*(.1+2.99*u))
					point.x*=1.-v
					point.z*=1.-v
					st.set_normal(Vector3(1,0,-side*.66*cos(u*PI)).normalized())
					st.add_vertex(point)
				Candy.join_row(st,j,8)
			S.add(boat,st.commit(),Vector3.ZERO,PAINT[k%6] if i in [2,6,7] else ivory)
	S.batch(boat)

func coast(o,i):
	if i==3: lighthouse(o)
	if i%4==0:
		for j in 3:
			var p=Vector3(-10.96,0,j*5.-5.)
			S.cyl(o,p+Vector3.UP*1.31,.044,2.78,wood)
			S.cyl(o,p+Vector3.UP*2.43,1.57,.76,PAINT[(j+i)%6],.08,16)
			S.cyl(o,p+Vector3.UP*2.07,1.59,.13,ivory,-1,16)
			S.box(o,p+Vector3(0,.38,.74),Vector3(1.95,.13,.68),ivory)
	elif i%4==1: lodge(o,Vector3(-18,0,0),-1,"#f5e1b1")
	elif i%4==2:
		for j in 3:
			var p=Vector3(-13.5,0,j*5.1-5.1)
			S.box(o,p+Vector3.UP*1.43,Vector3(3.7,2.92,4.15),PAINT[(j+i)%6])
			for s in [-1,1]:
				S.box(o,p+Vector3(0,3.29,s*1.19),Vector3(4.4,.15,2.68),ivory,Vector3(s*.43,0,0))
				S.box(o,p+Vector3(1.87,1.37,s*.97),Vector3(.14,2.8,.14),ivory)
			S.box(o,p+Vector3(1.87,1.26,0),Vector3(.11,2.49,1.67),wood)
			for l in 8: S.box(o,p+Vector3(1.95,1.45+.11*l,0),Vector3(.09,.083,1.2),ivory)
	elif i!=3:
		for j in 4: tree(o,Vector3(-rng.randf_range(12,21),0,j*5-7.5),0)
	if i%3==1:
		S.box(o,Vector3(22,.53,4),Vector3(19,.37,2.51),wood)
		for j in 5:
			for z in [2.84,5.16]: S.cyl(o,Vector3(14+j*4,.39,z),.16,2.24,wood)
		sailing(o,Vector3(23,-.13,-2),i)
	elif i%3==2: sailing(o,Vector3(35,-.13,2),i)
	else:
		for z in [-5,5]: tree(o,Vector3(10.8,0,z),0)

func mill(o,side):
	var p=Vector3(16*side,0,0)
	S.cyl(o,p+Vector3.UP*5,3.35,10,lime,2.04,32)
	S.cyl(o,p+Vector3.UP*11.15,2.51,2.54,slate,.53,32)
	for y in [1.,5.7,9.96]:
		S.cyl(o,p+Vector3.UP*y,3.74-y*.128,.33,wood,-1,32)
	for k in 12:
		var a=k*TAU/12
		var dir=Vector3(sin(a),0,cos(a))
		S.box(o,p+dir*2.93+Vector3.UP*3.61,Vector3(.61,1.28,.18),lamp,Vector3(0,a,0))
		S.cyl(o,p+dir*3.54+Vector3.UP*6.37,.047,1.18,wood)
	S.cyl(o,p+Vector3.UP*5.8,3.67,.24,wood,-1,32)
	C.ring(o,p+Vector3.UP*6.9,3.47,3.61,wood)
	var rotor=pivot(o,p+Vector3(0,9.47,3.23))
	sails.append(rotor)
	S.cyl(rotor,Vector3.ZERO,.59,2.42,enamel,-1,24,AXIS)
	for i in 4:
		var t=i*PI/2
		var dir=Vector3(sin(t),cos(t),0)
		var across=Vector3(cos(t),-sin(t),0)
		S.box(rotor,dir*4.,Vector3(.23,8.45,.28),wood,Vector3(0,0,-t))
		S.box(rotor,dir*5.42+across*.81,Vector3(1.45,5.38,.06),ivory,Vector3(0,0,-t))
		S.box(rotor,dir*5.41+across*1.52,Vector3(.09,5.73,.15),wood,Vector3(0,0,-t))
		for j in 12:
			S.box(rotor,dir*(2.72+.49*j)+across*.81,Vector3(1.6,.086,.14),enamel if j in [0,11] else wood,Vector3(0,0,-t))
	S.batch(rotor)

func orchard(o,i):
	if i in [5,18]: mill(o,-1)
	if i%7==1: lodge(o,Vector3(18,0,-1),1,"#c15534")
	for side in [-1,1]:
		flower.flowerbed(o,side,rng)
		for y in [.59,1.09]:
			S.box(o,Vector3(11.*side,y,0),Vector3(.12,.18,20.),wood)
		for j in 6: S.box(o,Vector3(side*11.,.65,j*3.32-8.3),Vector3(.18,1.58,.18),wood)
		if (side==-1 and i in [5,18]) or (side==1 and i%7==1): continue
		for j in 3:
			tree(o,Vector3(side*(14.7+sin(i*2.1)),0,j*6.6-6.6),1)
		if i%4==2:
			for j in 2:
				var p=Vector3(side*23,0,j*6-3)
				S.cyl(o,p+Vector3.UP*4.73,2.6,9.6,zinc,-1,28)
				for k in 12: C.ring(o,p+Vector3.UP*(.58+k*.8),2.57,2.68,iron)
				S.cyl(o,p+Vector3.UP*10.45,2.73,1.96,enamel,.31,28)
		else:
			for j in 2: tree(o,Vector3(side*21.3,0,j*9-4.),3)

func bridge(o,side,farm):
	var beam=wood if farm else enamel
	var x=side*8.83
	S.box(o,Vector3(x,.19,0),Vector3(.76,.62,20),stone)
	# Each pair of ribs is contained within a shuffled section.
	for z in [-8.6,8.6]:
		var p=Vector3(x,0,z)
		S.box(o,p+Vector3.UP*3.9,Vector3(.52,8.,.52),beam)
		S.box(o,p+Vector3.UP*.74,Vector3(.93,1.64,.93),stone)
		C.line(o,p+Vector3.UP*5.26,p+Vector3(-side*2.87,7.45,0),.18,beam)
		if side==1:
			S.box(o,Vector3(0,7.67,z),Vector3(18.3,.56,.64),beam)
			S.box(o,Vector3(0,7.34,z),Vector3(13,.065,.24),ribbon)
	for y in [2.,7.7]:
		S.box(o,Vector3(x,y,0),Vector3(.37,.36,17.2),beam)
	for j in 6:
		var z=j*2.86-8.58
		C.line(o,Vector3(x,2,z),Vector3(x,7.7,z+2.86),.12,beam)
		C.line(o,Vector3(x,7.7,z),Vector3(x,2,z+2.86),.12,beam)
		C.line(o,Vector3(x,.4,z),Vector3(x,2,z),.07,zinc)

func lookout(o,p):
	for x in [-1,1]:
		for z in [-1,1]:
			var foot=p+Vector3(x*3.,0,z*3.)
			C.line(o,foot,p+Vector3(x*1.91,13.,z*1.91),.24,wood)
			for y in [0.,6.]:
				C.line(o,foot+Vector3(-x*.5,y,0),foot+Vector3(-5.*x,y+6.,-.65*z),.11,wood)
				C.line(o,foot+Vector3(0,y,-z*.5),foot+Vector3(-.65*x,y+6.,-5.*z),.11,wood)
	windows(o,p+Vector3.UP*13.92,Vector3(4.8,3.12,4.8),"#d3925a",true)
	for y in [12.3,15.5]: S.box(o,p+Vector3.UP*y,Vector3(6.3,.37,6.3),wood)
	S.cyl(o,p+Vector3.UP*16.67,4.7,2.35,slate,.15,4,Vector3(0,PI/4,0))
	S.cyl(o,p+Vector3.UP*18.2,.08,2.33,zinc)

func gallery(o):
	S.box(o,Vector3(0,7.4,0),Vector3(20.7,.74,20),wood)
	S.box(o,Vector3(0,7.96,0),Vector3(21.1,.47,20),land.surface("snow_02",2.))
	for j in 4:
		var z=j*5.-7.5
		S.box(o,Vector3(0,6.92,z),Vector3(19.6,.62,.55),wood)
		for side in [-1,1]:
			var p=Vector3(side*8.83,0,z)
			S.box(o,p+Vector3.UP*3.45,Vector3(.62,7.1,.62),wood)
			S.box(o,p+Vector3.UP*1.03,Vector3(1.08,2.2,1.12),stone)
			C.line(o,p+Vector3.UP*4.52,p+Vector3(-side*2.65,6.91,0),.24,wood)
			S.box(o,p+Vector3(-side*2.9,6.55,0),Vector3(.35,.14,2.47),ribbon)

func gondola(o):
	for side in [-1,1]:
		var end=side*22.
		var p=Vector3(end,0,0)
		S.cyl(o,p+Vector3.UP*6.4,.58,13.,iron,.36)
		S.box(o,p+Vector3.UP*12.84,Vector3(1.22,.63,9.74),zinc)
		var car=pivot(o,Vector3(0,0,side*3.6))
		car.set_meta("end",end)
		cabins.append(car)
		for j in 16:
			var x=-22.+j*2.75
			C.line(o,Vector3(x,11.85+.002*x*x,side*3.6),Vector3(x+2.75,11.85+.002*pow(x+2.75,2),side*3.6),.046,iron)
		S.cyl(car,Vector3.UP*.71,.084,1.46,iron)
		C.loft(car,[[-3.,1.4,-1.,1.,.36],[-2.5,1.81,-1.32,1.32,.32],[-1.93,1.81,-1.32,1.32,.32]],enamel)
		C.loft(car,[[-1.93,1.81,-1.32,1.32,.32],[-.32,1.63,-1.13,1.13,.32]],S.paint("#204059",.17,.55))
		C.loft(car,[[-.32,1.68,-1.19,1.19,.32],[0.,1.5,-1.,1.,.28]],enamel)
		for s in [-1,1]:
			for x in [-.73,.73]: C.line(car,Vector3(x,-2,s*1.32),Vector3(x,-.32,s*1.13),.056,zinc)
		S.box(car,Vector3(0,-2.13,0),Vector3(3.64,.1,2.66),ribbon)
		S.batch(car)

func snowfall(o):
	# One draw per nearby section. Keep the centre of the driving lane clear.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 280:
		var p=Vector3(rng.randf_range(6.7,18.)*(-1 if j%2 else 1),rng.randf()*9.,rng.randf_range(-10.,10.))
		st.set_color(Color(rng.randf(),rng.randf(),1.))
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			st.set_uv(corner)
			st.add_vertex(p)
	var drift=S.add(o,st.commit(),Vector3.ZERO,flurry)
	drift.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drift.visibility_range_end=65.
	drifts.append(drift)

func mountain(o,i):
	var snow=map==4
	if snow:
		if i in [5,6,17,18]: gallery(o)
		else: snowfall(o)
	if snow and i in [3,13,24]: gondola(o)
	if not snow and i in [3,10,21]: lookout(o,Vector3(-17,0,0))
	for side in [-1,1]:
		if not snow and i in [4,5,6,7]:
			if i in [4,7]: bridge(o,side,false)
			if side==1: continue
		if i%7==1 and side==1:
			lodge(o,Vector3(17.,0,0),1,"")
		elif snow or i not in [3,10,21] or side==1:
			for j in 4:
				var x=rng.randf_range(12.6,20.1)
				tree(o,Vector3(side*x,0,j*5.-7.5),map)
		if snow:
			if i%3==2: land.prop(o,"rock_07",Vector3(side*21.3,-1.,2.),38.,i*.34)
			for j in 2:
				var p=Vector3(side*9.08,0,j*10.-5.)
				S.cyl(o,p+Vector3.UP*1.18,.065,2.47,enamel)
				for y in [1.49,2.21]: S.cyl(o,p+Vector3.UP*y,.074,.27,ribbon)
				S.oval(o,p+Vector3(side*2.74,-.36,0),Vector3(3.1,.89+rng.randf()*.48,5.72),land.surface("snow_02",2.))
		else:
			for j in 4:
				var p=Vector3(side*8.87,0,j*5.-2.)
				S.box(o,p+Vector3.UP*.59,Vector3(.15,1.33,.15),ivory)
				S.box(o,p+Vector3.UP*1.11,Vector3(.17,.32,.17),iron)
				S.box(o,p+Vector3.UP*1.14,Vector3(.13,.11,.19),ribbon)

func clock_tower(o):
	var p=Vector3(15,0,0)
	windows(o,p+Vector3.UP*7.81,Vector3(5.56,15.6,5.56),"#b75d45")
	S.box(o,p+Vector3.UP*17.4,Vector3(5.8,5.7,5.8),lime)
	for y in [1.3,6.2,12.4,14.81,20.04,20.45]:
		S.box(o,p+Vector3.UP*y,Vector3(6.34,.29,6.34),ivory)
	for i in 4:
		var face=pivot(o,p+Vector3.UP*17.5)
		face.rotation.y=i*PI/2
		S.cyl(face,Vector3.BACK*2.96,2.23,.27,bronze,-1,40,AXIS)
		S.cyl(face,Vector3.BACK*3.11,2.04,.09,ribbon,-1,40,AXIS)
		for k in 12:
			var angle=k*TAU/12
			S.box(face,Vector3(sin(angle)*1.79,cos(angle)*1.79,3.17),Vector3(.1,.31,.052),iron,Vector3(0,0,-angle))
		for angle in [-1.06,.88]:
			S.box(face,Vector3(sin(angle)*.65,cos(angle)*.65,3.21),Vector3(.15,1.52,.08),iron,Vector3(0,0,-angle))
		S.batch(face)
	S.cyl(o,p+Vector3.UP*22.96,4.69,5.,slate,1.12,4,Vector3(0,PI/4,0))
	S.cyl(o,p+Vector3.UP*26.33,.9,2.32,bronze,.07)

func tram(o):
	var p=Vector3(12.3,0,0)
	for x in [-1,1]:
		S.box(o,p+Vector3(x*.79,.14,0),Vector3(.12,.17,20.),zinc)
		for z in [-7,7]:
			S.box(o,p+Vector3(x*2.51,2.52,z),Vector3(.17,5.2,.17),iron)
			C.line(o,p+Vector3(x*2.51,3.7,z),p+Vector3(0,5.,z),.084,iron)
			S.cyl(o,p+Vector3(x*.92,.49,z*.68),.43,.25,iron,-1,16,Vector3(0,0,PI/2))
	S.box(o,p+Vector3.UP*5.18,Vector3(5.83,.25,17.11),slate)
	S.box(o,p+Vector3.UP*2.12,Vector3(2.88,2.87,13.11),enamel)
	S.box(o,p+Vector3.UP*2.51,Vector3(2.9,1.87,13.14),ivory)
	for j in 10:
		S.box(o,p+Vector3(0,2.52,1.27*j-5.71),Vector3(2.93,1.23,1.11),lamp)
	for x in [-.69,.69]:
		S.box(o,p+Vector3(x,2.52,0),Vector3(1.21,1.23,13.2),lamp)
		S.cyl(o,p+Vector3(x,1.18,6.62),.19,.13,ribbon,-1,20,AXIS)
	S.box(o,p+Vector3.UP*3.68,Vector3(3.06,.24,13.45),slate)

func town(o,i):
	if i==5: clock_tower(o)
	if i in [3,13]: tram(o)
	for side in [-1,1]:
		var phase=posmod(i+side*2,6)
		S.box(o,Vector3(side*17.7,.023,0),Vector3(18.4,.23,20.),stone)
		for j in 2:
			var h=3.1*(6+posmod(i*7+j*3+side,10))
			var p=Vector3(side*(28.+j*11),0,j*7.-3.)
			windows(o,p+Vector3.UP*h*.5,Vector3(10.24,h,14.8),"#98a8ae",true)
			S.box(o,p+Vector3.UP*h,Vector3(10.5,.36,15.),zinc)
			S.box(o,p+Vector3.UP*(h+1.16),Vector3(6.1,2.17,6.2),stone)
		if side==1 and i in [3,5,13]: continue
		if phase==0:
			var p=Vector3(side*17.,18,0)
			var fabric=S.paint("#fff9ea",.84)
			fabric.vertex_color_use_as_albedo=true
			S.add(o,envelope,p,fabric)
			S.box(o,p-Vector3.UP*6.93,Vector3(1.67,1.59,1.67),wood)
			for s in [-1,1]:
				C.line(o,p+Vector3(s*.78,-6.3,0),p+Vector3(s*.77,-4.2,0),.057,iron)
			for z in [-5,5]: tree(o,Vector3(side*13.,0,z),3)
			continue
		var h=3.1*(3+phase%4)
		var p=Vector3(side*17.42,0,0)
		windows(o,p+Vector3.UP*h*.5,Vector3(10.6,h,18.66),PAINT[phase])
		for y in [3.1,h-.52,h]:
			S.box(o,p+Vector3.UP*y,Vector3(11.32,.31,19.1),ivory)
		for z in [-9.23,-4.68,0,4.68,9.23]:
			S.box(o,p+Vector3(-side*5.31,h*.5,z),Vector3(.33,h,.36),ivory)
		for k in 20:
			S.box(o,p+Vector3(-side*6.11,2.93,k*.92-8.74),Vector3(1.83,.14,.92),ivory if k%2 else PAINT[i%6],Vector3(0,0,side*.23))
		tree(o,Vector3(side*10.56,.11,-5.95),3)
	if i%5==0:
		for j in 16:
			var x=j*1.1-8.25
			var y=7.1+.024*x*x
			S.box(o,Vector3(x,y,0),Vector3(1.14,.046,.046),iron,Vector3(0,0,.048*x))
			S.cyl(o,Vector3(x,y-.42,0),.034,.79,PAINT[j%6],.43,4,Vector3(0,PI/4,0))
		for s in [-1,1]: S.cyl(o,Vector3(s*8.81,4.61,0),.088,9.46,iron)

func build(o,i):
	rng.seed=9081+map*143+i
	for side in [-1,1]:
		var water=side==1 and (map==0 or (map==2 and i in [4,5,6,7]))
		land.roadbed(o,side,water)
		if map!=7: land.verge(o,map,i,side,water)
		if map in [0,1,2,7] and not water:
			for j in 3:
				land.prop(o,"shrub_04",Vector3(side*(12.2+j*2.18),-.12,-7.1+j*.95),5.8+j*1.1,i+j*1.32)
		if not water and map!=3: bank(o,side,i*2.39+side)
		if map in [1,2] and not water: land.grass(o,rng,side)
		if map==1 and i in [7,21]: bridge(o,side,true)
	match map:
		0: coast(o,i)
		1: orchard(o,i)
		2,4: mountain(o,i)
		3: town(o,i)
		7: park.build(o,i,self)
	S.batch(o)
