extends RefCounted
const S=preload("shapes.gd")
const SKIES=["ingwe_beach_sunny","rolling_hills","alps_field","rooftop_day","snowy_hillside","skylit_garage"]
const GROUND=["coast_sand_01","grass_ground","grass_ground","gravel_concrete","snow_02"]
var road = ShaderMaterial.new()
var sea = ShaderMaterial.new()
var materials={}
var ground
var bark
var branches=ShaderMaterial.new()

func surface(asset,repeat=1.0):
	var key=asset+str(repeat)
	if materials.has(key): return materials[key]
	var m=StandardMaterial3D.new()
	m.albedo_texture=load("res://assets/nature/"+asset+".jpg")
	m.uv1_scale=Vector3(repeat,repeat,1)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness=0.89
	materials[key]=m
	return m

func prepare(kind,sky):
	road.shader=preload("road.gdshader")
	road.set_shader_parameter("asphalt",load("res://assets/nature/clean_asphalt.jpg"))
	road.set_shader_parameter("wear",load("res://assets/nature/worn_asphalt.jpg"))
	sea.shader=preload("waves.gdshader")
	sea.set_shader_parameter("ripples",preload("res://assets/nature/grey_plaster.jpg"))
	sea.set_shader_parameter("lake",kind==2)
	sea.set_shader_parameter("shore",kind in [0,2])
	ground=surface(GROUND[mini(kind,4)],5.0).duplicate()
	if kind in [1,2]: ground.albedo_color=Color("#9aba72")
	var which="twig" if kind in [2,4] else "leaves"
	branches.shader=preload("foliage.gdshader")
	branches.set_shader_parameter("leaves",load("res://assets/nature/"+which+"_diff.jpg"))
	branches.set_shader_parameter("mask",load("res://assets/nature/"+which+"_alpha.jpg"))
	branches.set_shader_parameter("snowy",kind==4)
	bark=surface("palm_bark",2.0)
	sky.set_shader_parameter("panorama",load("res://assets/nature/"+SKIES[kind]+".hdr"))
	sky.set_shader_parameter("exposure",[4.7,0.7,1.65,1.82,1.48,2.3][kind])
	sky.set_shader_parameter("rotation",[0.08,0.0,0.3,0.76,0.77,0.16][kind])
	sky.set_shader_parameter("studio",float(kind==5))

func strip(o,x,y,width,m):
	var mesh=PlaneMesh.new()
	mesh.size=Vector2(width,20.004)
	S.add(o,mesh,Vector3(x,y,0),m)

func roadbed(o,side,water):
	if side<0: strip(o,0,0,16.2,road)
	strip(o,side*(10.65 if water else 29.05),-0.065,5.1 if water else 42.0,ground)
	if water: strip(o,43.1,-0.16,60,sea)
	var metal=S.paint("#aab3bd",0.34,0.53)
	for y in [0.49,0.68]:
		S.box(o,Vector3(8.24*side,y,0),Vector3(0.15,0.095,20),metal)
	S.box(o,Vector3(8.29*side,0.585,0),Vector3(0.046,0.15,20),"#687581")
	for j in 5:
		var p=Vector3(8.35*side,0.30,j*4-8)
		S.box(o,p,Vector3(0.12,0.84,0.12),"#53606a")
		S.box(o,p+Vector3(-side*0.198,0.31,0),Vector3(0.044,0.11,0.10),S.paint("#fff2c1",0.24,0.2,0.62))

# Each palm leaf has an arching spine with alternating individual leaflets.
func palm(o,p,rng):
	var size=rng.randf_range(0.76,1.28)
	var start=p+Vector3.UP*size*5
	var lean = rng.randf_range(-0.16,0.16)
	S.cyl(o,p+Vector3.UP*size*2.47,0.19,5.17*size,bark,0.105,10,Vector3(0,0,lean))
	start.x-=sin(lean)*size*2.5
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var v=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var lateral=v.cross(Vector3.UP)
		var rise = 1.25+i*0.17
		var len_leaf = 3.35-i*0.079
		var col=Color("#315024").lerp(Color("#99aa3a"),i/18.0)
		st.set_color(col)
		for k in 10:
			var t=k*0.1
			var a=start+size*(v*len_leaf*t+Vector3.UP*t*(rise-2.45*t))
			var b=start+size*(v*len_leaf*(t+0.1)+Vector3.UP*(t+0.1)*(rise-2.45*(t+0.1)))
			for sign_x in [-1,1]:
				var extent=size*((lateral*sign_x-Vector3.UP*0.72)*0.39*sin(PI*(0.1+t*0.85))+v*0.41)
				var n=(b-a).cross(extent).normalized()
				S.quad(st,a,b,b+extent*0.91,a+extent,n*signf(n.y))
	st.index()
	var mat=S.paint("#babfac")
	mat.vertex_color_use_as_albedo=true
	S.add(o,st.commit(),Vector3.ZERO,mat)

func branch(st,base,tip,lateral,uv,extent,tint):
	var normal=(tip-base).cross(lateral).normalized()
	if normal.y<0: normal=-normal
	for corner in [Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(0,0)]:
		st.set_uv(uv+corner*extent)
		st.set_normal((normal+Vector3.UP*0.67).normalized())
		st.set_color(tint)
		st.add_vertex(tip.lerp(base,corner.y)+lateral*(corner.x-0.5))

func fir(o,p,rng,snow):
	var h=rng.randf_range(6.0,12.0)
	S.cyl(o,p+Vector3.UP*h*0.46,0.18,h*0.94,bark,0.035,9)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 13:
		var y=0.24+j*0.062
		for k in 10:
			var a=TAU*(k+j*0.416)/10
			var radius=h*(1.11-y)*rng.randf_range(0.20,0.29)
			var base=p+Vector3.UP*h*y
			var tip=base+Vector3(sin(a)*radius,radius*(y-0.86)+0.15,cos(a)*radius)
			var width=Vector3(cos(a),0,-sin(a))*radius
			var color=Color(0.63,0.83,0.76).lightened(rng.randf()*0.27)
			branch(st,base,tip,width*1.16,Vector2(0.621,0.427),Vector2(0.375,0.407),color)
			branch(st,base,tip,Vector3.UP*radius*0.9+width*0.29,Vector2(0.621,0.427),Vector2(0.375,0.407),color)
	S.add(o,st.commit(),Vector3.ZERO,branches)

func orchard(o,p,rng,fruit,foliage=branches):
	var h=rng.randf_range(2.6,3.98)
	S.cyl(o,p+Vector3.UP*h*0.40,0.205,h*0.91,bark,0.083,9)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 12:
		var v=Vector3(cos(j*2.4),0,sin(j*2.4))
		var center=p+v*(0.63+0.62*sin(j*2.3))+Vector3.UP*(h+rng.randf_range(-0.28,0.97))
		preload("coachwork.gd").line(o,p+Vector3.UP*h*0.48,center,0.059,bark)
		for k in 16:
			var a=k*2.4
			var side=Vector3(cos(a),0,-sin(a))
			var dir=Vector3(sin(a),rng.randf_range(-0.33,0.97),cos(a)).normalized()
			var color=Color("#7f966a").lightened(rng.randf()*0.39)
			var tip=center+dir*rng.randf_range(0.88,1.51)
			branch(st,center-Vector3.UP*0.12,tip,(side+Vector3.UP*rng.randf_range(-0.6,0.65))*1.29,Vector2.ZERO,Vector2(0.85,0.85),color)
		if fruit: S.oval(o,center+v*0.57-Vector3.UP*0.48,Vector3.ONE*0.10,"#b42215")
	S.add(o,st.commit(),Vector3.ZERO,foliage)

func grass(o,rng,side):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 162:
		var a=Vector3(side*rng.randf_range(8.5,14),-.078,rng.randf_range(-10,10))
		var green=Color("#344519").lerp(Color("#967b30"),rng.randf())
		for j in 5:
			var out=Vector3(sin(j*2.4+i),0,cos(j*2.4+i))
			var b=out.cross(Vector3.UP)*.019
			var base=a+out*.052
			var tip=base+out*.115+Vector3.UP*rng.randf_range(.11,.36)
			for v in [base-b,base+b,tip]:
				st.set_normal((Vector3.UP+out*.72).normalized())
				st.set_color(green if v==tip else green.darkened(.49))
				st.add_vertex(v)
	var mat=S.paint("#e5dfa4",.84)
	mat.vertex_color_use_as_albedo=true
	var patch=S.add(o,st.commit(),Vector3.ZERO,mat)
	patch.set_meta("keep",true)
	patch.visibility_range_end=54
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Keep the original mesh LODs separate from the batched road sections.
var props={}
func prop(o,key,p,factor,angle):
	if not props.has(key):
		var path="res://assets/roadside/"+key+"/"
		var base=path+"textures/"+key
		var mesh=load("res://assets/roadside/"+key+".res")
		var mat
		if key=="shrub_04":
			mat=ShaderMaterial.new()
			mat.shader=preload("foliage.gdshader")
			mat.set_shader_parameter("leaves",load(base+"_diff_1k.jpg"))
			mat.set_shader_parameter("mask",load(base+"_alpha_1k.png"))
		else:
			mat=ORMMaterial3D.new()
			mat.albedo_texture=load(base+"_diff_1k.jpg")
			mat.orm_texture=load(base+"_arm_1k.jpg")
			mat.normal_enabled=true
			mat.normal_texture=load(base+"_nor_gl_1k.jpg")
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		props[key]=[mesh,mat]
	var item=S.add(o,props[key][0],Vector3.ZERO,props[key][1])
	item.set_meta("keep",true)
	item.visibility_range_end=88.0
	item.visibility_range_end_margin=6.0
	item.transform=Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*factor),p)*item.mesh.get_meta("placement")

func verge(o,route,index,side,water):
	var phase=index*2.35+side
	if water or route in [2,4]:
		var x=12.9 if water else 11.4
		prop(o,"rock_07",Vector3(side*x,-0.18,5.6),8.2+3.1*sin(phase),phase)
		prop(o,"rock_07",Vector3(side*(x-0.7),-0.16,3.94),4.8,phase+2.1)
	if (water or route in [1,3]) and index%3==1:
		prop(o,"painted_wooden_bench",Vector3(9.7*side,-0.065,0),1.32,side*PI/2 if water else -side*PI/2)
	if route!=4 and not (route==3 and index in [3,6,13]):
		prop(o,"shrub_04",Vector3(side*9.4,-0.07,7),3.8+sin(phase),PI/2+0.26*sin(phase))
		prop(o,"shrub_04",Vector3(side*9.8,-0.07,-7),4.6+cos(phase),-PI/2)
