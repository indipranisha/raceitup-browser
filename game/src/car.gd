extends Node3D
const BRAND_LOGO=preload("res://assets/progressive-prateek.png")
const BUMPER_TEXT="CITZ. OF INDIA"
# Mount at the centre of each model's rear impact bar, measured in metres.
const BUMPER_HEIGHT=[0.487,0.609,0.736,0.458,0.574,.398,.348,.444,.485]
const Spec=preload("vehicle_spec.gd")
const C = preload("coachwork.gd")
const S = preload("shapes.gd")
const TYPES = ["Hatchback","SUV","Truck","Sedan","Minivan","Race car GT","Formula 1","Sedan · Renault Scala","SUV · Creta II"]
const PARTS = ["Body","Left front door","Right front door","Left rear door","Right rear door","Left front fender","Right front fender","Left rear fender","Right rear fender","Front bumper","Rear bumper","Bonnet","Roof","Tailgate"]
const OPEN_WHEEL_PARTS=["Body","Left front pod","Right front pod","Left rear pod","Right rear pod","Left nose","Right nose","Left rear fin","Right rear fin","Front wing","Rear diffuser","Nose","Air intake","Rear wing"]
const CRETA_SIGNATURE=3
const HORNS = ["Compact","Double tap","Touring","Creta Signature","Coach"]
const PALETTE = ["#ec1715","#ff6533","#ffa320","#ffd53b","#fff58b","#c4f632","#57d85d","#0cb98a","#11d9d8","#20aff9","#3571ff","#3045be","#6827d2","#b65dff","#fc72db","#ff3178","#7f2549","#815b48","#eaa570","#fffffc","#b3d3ed","#60768c","#23344f","#131921"]
const Vinyl = preload("vinyl.gd")
const BLACK = "#121a27"
var wheels = []
var shell
var glazing: ShaderMaterial
var seat: Node3D
var helmet: Node3D
var distant_tyres: Node3D
var rival_revision=-1
var lacquer
var model
var rest_height=0.0
var plate_number=0
const DOORS=[Vector3(-0.36,0.19,0.59),Vector3(-0.393,0.081,0.486),Vector3(-0.432,-0.081,0.242),Vector3(-0.392,0.08,0.489),Vector3(-0.404,0.029,0.414),
	Vector3(-.39,.13,.44),Vector3(-.184,.03,.375),Vector3(-.386,.096,.432),Vector3(-.39,.095,.444)]
var beams = []
var exhaust = []
var selected=-1
var light_state=-1
var height = 1.5
var length_z = 2.12
var radius = 0.39
var tyre_scale = 1.0
var hood = 1.0

static func design(i=0):
	return {"stripes":i in [0,5],"model":i,"body":PALETTE[[0,9,3,15,7,4,8,20,11][i]],"parts":{},"glass":"#243b54","tint":2,"finish":0,"tyre":1,"horn":CRETA_SIGNATURE if i==8 else i%HORNS.size(),"name":"","brand":"RACE IT UP","logo":"","vinyl":{"Left front door":[{"symbol":"07","scale":0.53,"angle":-7,"color":"#ffffff","flip":false,"x":0,"y":0}],"Right front door":[{"symbol":"07","scale":0.53,"angle":-7,"color":"#ffffff","flip":false,"x":0,"y":0}]} if i==0 else {}}

func forged_wheel(side):
	var forged=load("res://assets/coachwork/wheel%d.glb"%([0,1,2,3,4,3,2,3,1][model])).instantiate()
	forged.scale=Vector3(1.21 if model==6 else 1.0,1,1)*radius
	forged.rotation.y=PI if side<0 else 0.0
	return forged

func wheel(side,z,cheap):
	var pivot = Node3D.new()
	add_child(pivot)
	pivot.position = Vector3(side*(Spec.WIDTH[model]-(.147 if model>=5 else .18)),radius,z)
	var spin = Node3D.new()
	pivot.add_child(spin)
	wheels.append([pivot,spin,z<0])
	if not cheap:
		var forged=forged_wheel(side)
		spin.add_child(forged)
		# The caliper steers and follows suspension travel but never spins with the rotor.
		var caliper=Node3D.new()
		pivot.add_child(caliper)
		caliper.scale=forged.scale
		var enamel=S.paint("#bd3016" if model in [5,6,8] else "#82766e",.29,.37)
		S.oval(caliper,Vector3(side*.288,.05,.45),Vector3(.044,.227,.111),enamel)
		S.box(caliper,Vector3(side*.327,.053,.451),Vector3(.01,.175,.045),S.paint("#252831",.31,.59))
		return
	var rot=Vector3(0,0,PI/2)
	var alloy=S.paint("#aab2bb",0.26,0.72)
	var p=Vector3(side*0.132,0,0)
	S.cyl(spin,Vector3.ZERO,radius,0.255,BLACK,-1,20,rot)
	S.cyl(spin,p,radius*0.72,0.014,alloy,-1,20,rot)
	S.cyl(spin,p*1.08,radius*0.64,0.01,BLACK,-1,20,rot)
	for i in 5:
		var a=i*TAU/5
		S.box(spin,p*1.15+Vector3(0,cos(a),sin(a))*radius*0.39,Vector3(0.021,radius*0.56,0.034),alloy,Vector3(a,0,0))
	S.cyl(spin,p*1.21,radius*0.18,0.018,alloy,-1,12,rot)
	S.batch(spin)

func build(d,cheap=false,detailed=true):
	model=int(d.model)
	height=Spec.HEIGHT[model]
	length_z=Spec.LENGTH[model]
	hood=Spec.HOOD[model]
	var axle=Spec.AXLES[model]
	radius=axle.z*[0.937,1.0,1.057][int(d.tyre)]
	rest_height=radius-axle.z
	var path="res://assets/vehicles/"+Spec.FILES[model]
	var mesh=load(path+".res")
	var box=mesh.get_aabb()
	lacquer=ShaderMaterial.new()
	lacquer.shader=preload("vehicle.gdshader")
	var colors=PackedVector4Array()
	for key in PARTS:
		var col=Color(d.parts.get(key,d.body))
		colors.append(Vector4(col.r,col.g,col.b,1))
	var tc=Color(d.glass)
	var metres=Vector3(Spec.WIDTH[model]*1.072,height,length_z)
	var params={
		"brand_logo":BRAND_LOGO,"paint":colors,"model":model,
		"center":box.get_center(),"extent":box.size*0.5,"metres":metres,
		"axle":axle,"doors":DOORS[model],"tint":Vector3(tc.r,tc.g,tc.b),
		"tint_strength":[0.15,0.33,0.52,0.81][int(d.tint)],
		"finish":[0.185,0.25,0.53][int(d.finish)],"player":not cheap,
		"selected":selected,"stripes":d.stripes}
	if model<5:
		params.original=load(path+"_diffuse.jpg")
		params.details=load(path+"_normal.jpg")
		params.orm=load(path+"_orm.jpg")
	else:
		# The new Blender meshes are authored at real scale, including
		# wheel clearance. Their AABBs include mirrors and spoilers.
		params.center=Vector3.UP*height*.5
		params.extent=Vector3(Spec.WIDTH[model],height*.5,length_z)
		params.metres.x=Spec.WIDTH[model]
	for key in params: lacquer.set_shader_parameter(key,params[key])
	shell=S.add(self,mesh,Vector3.ZERO,lacquer)
	shell.rotation.y=PI
	shell.scale=metres*Vector3(2,1,2)/box.size
	shell.position=-(shell.basis*box.get_center())+Vector3.UP*(height*0.5+rest_height)
	if model>=5:
		shell.scale=Vector3.ONE
		shell.position=Vector3.UP*rest_height
	for side in [-1,1]:
		for a in [axle.x,axle.y]:
			wheel(side,a*length_z,cheap)
	if cheap:
		mount_traffic_plates()
		# Blender shells have no baked tyres. Keep four silhouettes in
		# one low-poly surface when spinning assemblies drop out of range.
		if model>=5:
			distant_tyres=Node3D.new()
			add_child(distant_tyres)
			for w in wheels:
				S.cyl(distant_tyres,w[0].position,radius,.255,BLACK,-1,12,Vector3(0,0,PI/2))
			S.batch(distant_tyres)
			distant_tyres.visible=false
	else:
		mount_plate()
		if model<5: undercarriage(axle)
		apply_art(d)
		for side in [-1,1]:
			var beam=SpotLight3D.new()
			beam.position=Vector3(side*0.61,hood*0.72,-length_z-0.05)
			beam.rotation.x=-0.15
			beam.spot_range=38
			beam.spot_angle=28
			beam.spot_attenuation=0.56
			beam.light_energy=5
			add_child(beam)
			beams.append(beam)
			if model!=6 or side==1: fit_exhaust(side)
		if model==6 or detailed: mount_pilot(params)
	var shade=ShaderMaterial.new()
	shade.shader=preload("contact.gdshader")
	var patch=PlaneMesh.new()
	patch.size=Vector2(metres.x*2.64,length_z*2.33)
	shade.set_shader_parameter("footprint",patch.size*.5)
	shade.set_shader_parameter("track",absf(wheels[0][0].position.x))
	shade.set_shader_parameter("axles",Vector2(axle.x,axle.y)*length_z)
	var contact=S.add(self,patch,Vector3.UP*.012,shade)
	contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lights(false,false)

func mount_pilot(params):
	var open=model==6
	var pilot=(preload("res://assets/coachwork/single_seater.glb") if open else preload("res://assets/coachwork/pilot.glb")).instantiate()
	pilot.name="Pilot"
	helmet=pilot.get_node("Helmet")
	add_child(pilot)
	if open:
		pilot.position=Vector3(0,.734+rest_height,.158)
		return
	# Eye heights and seat rails are in chassis coordinates, independent of tyre size.
	var eye_height=[1.25,1.47,1.54,1.17,1.54,1.044,0.,1.21,1.305][model]
	var rail=[.045,-.08,-.38,-.035,-.21,.066,0.,.012,-.015][model]
	pilot.position=Vector3(-.39,eye_height+rest_height,rail)
	if model==5: pilot.scale.y=.9
	seat=pilot
	glazing=ShaderMaterial.new()
	glazing.shader=preload("glass.gdshader")
	for key in params: glazing.set_shader_parameter(key,params[key])
	glazing.set_shader_parameter("artwork",lacquer.get_shader_parameter("artwork"))
	set_cabin_detail(true)

func set_cabin_detail(enabled):
	# Auto can step down mid-race. Keep the seat hidden below the exterior
	# root so switching cameras cannot accidentally re-enable it on Low.
	if not glazing: return
	for mesh in seat.get_children(): mesh.visible=enabled
	lacquer.set_shader_parameter("glazed",enabled)
	lacquer.next_pass=glazing if enabled else null

func undercarriage(axle):
	# Cover the open underside of the scanned bodies. Half shafts stop
	# just inside the hubs, leaving the tyre independent of suspension travel.
	var frame=Node3D.new()
	add_child(frame)
	frame.position.y=rest_height
	var steel=S.paint("#21242a",.62,.29)
	var height=[.234,.345,.45,.223,.25][model]
	var width=Spec.WIDTH[model]-.34
	S.box(frame,Vector3(0,height+.041,0),Vector3(width*1.94,.102,length_z*1.56),steel)
	for z in [axle.x,axle.y]:
		C.line(frame,Vector3(-width-.12,axle.z,z*length_z),Vector3(width+.12,axle.z,z*length_z),.046,steel,12)
		for side in [-1,1]:
			S.cyl(frame,Vector3(side*width,axle.z,z*length_z),axle.z*1.04,.035,steel,-1,36,Vector3(0,0,PI/2))
	if model in [1,2]:
		for side in [-1,1]:
			var x=side*(Spec.WIDTH[model]-.043)
			var step_y=height-.043
			S.box(frame,Vector3(x,step_y,-.08),Vector3(.175,.058,1.92),steel)
			C.line(frame,Vector3(x+side*.085,step_y,-1.04),Vector3(x+side*.085,step_y,.88),.014,S.paint("#abb1bc",.28,.73),12)
	if model==2:
		for side in [-1,1]:
			C.line(frame,Vector3(side*.52,1.744,.37),Vector3(side*.52,1.86,.37),.032,steel,12)
		C.line(frame,Vector3(-.62,1.852,.37),Vector3(.62,1.852,.37),.035,steel,16)
	S.batch(frame)

func fit_exhaust(side):
	# Locate the mouth of each outlet in body space. Formula uses one central tip.
	var x=[.54,.607,.67,.59,.63,.602,0.,.602,.602][model]*side
	var y=[.216,.275,.35,.21,.251,.195,.203,.23,.265][model]+rest_height
	var z=[2.02,2.266,2.631,2.31,2.539,2.349,2.539,2.225,2.164][model]
	var tip=Vector3(x,y,z)
	var radius=.066 if model in [5,6] else .051
	var rot=Vector3(PI/2,0,0)
	S.cyl(self,tip-Vector3.BACK*.09,radius,.18,S.paint("#706960",.22,.82),-1,24,rot)
	S.cyl(self,tip,radius*.81,.005,S.paint("#100e11"),-1,24,rot)
	if model<5:
		var elbow=tip+Vector3.FORWARD*.158
		C.line(self,elbow,elbow+Vector3(-side*.14,.17,-.29),radius*.92,S.paint("#38383a",.39,.57),14)
	var plume=Node3D.new()
	add_child(plume)
	plume.position=tip
	plume.visible=false
	exhaust.append(plume)
	var fire=ShaderMaterial.new()
	fire.shader=preload("afterburn.gdshader")
	fire.set_shader_parameter("side",float(side))
	# Crossed translucent sheets keep volume from the high chase angle.
	for angle in [0.,1.19]:
		var sheet=QuadMesh.new()
		sheet.size=Vector2(.49,1.19)
		var flame=S.add(plume,sheet,Vector3(0,-.023,.594),fire)
		flame.basis=Basis(Vector3.FORWARD,angle)*Basis(Vector3.RIGHT,-PI/2)
		flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func afterburn(power,tick,reduced):
	for jet in exhaust:
		jet.visible=power>.025
		if not jet.visible: continue
		var material=jet.get_child(0).material_override
		material.set_shader_parameter("clock",0. if reduced else float(tick%36000)/60.)
		material.set_shader_parameter("power",power)
		jet.scale.z=(.26+.74*power)*(.63 if reduced else 1.)

func mount_traffic_plates():
	var city_font=FontVariation.new()
	city_font.base_font=preload("res://assets/nunito.ttf")
	city_font.variation_embolden=0.8
	city_font.variation_transform=Transform2D(Vector2.RIGHT,Vector2(-0.24,1),Vector2.ZERO)
	var white=S.paint("#fffdf3").duplicate()
	white.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for front in [false,true]:
		var plate=Node3D.new()
		plate.name="FrontPlate" if front else "RearPlate"
		add_child(plate)
		var y=[0.407,0.54,0.647,0.376,0.536,.385,.18,.403,.427][model] if front else BUMPER_HEIGHT[model]
		plate.position=Vector3(0,y+rest_height,-length_z if front else length_z)
		plate.rotation.y=PI if front else 0.0
		plate.scale=Vector3(0.82,0.82,1.0)
		var rim=S.box(plate,Vector3(0,0,-0.021),Vector3(0.704,0.302,0.05),S.paint("#abb5c6",0.31,0.78))
		var face=S.box(plate,Vector3.BACK*0.007,Vector3(0.682,0.280,0.009),white)
		var city=S.label3(plate,"",Vector3(0,0.082,0.016),0.098,Vector3.ZERO,"#c51d30")
		city.name="City"
		city.font=city_font
		var number=S.label3(plate,"",Vector3(0,-0.048,0.016),0.138,Vector3.ZERO,"#102957")
		number.name="Number"
		for label in [city,number]: label.outline_size=0
		for piece in [rim,face,city,number]: piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_plate(t):
	plate_number=t.number
	var digits=str(plate_number)
	for plate in [$FrontPlate,$RearPlate]:
		plate.get_node("City").text=t.city
		plate.get_node("Number").text="NO. %d"%t.id if t.has("id") else digits.left(3)+" "+digits.right(3)

# Independent of the editable atlas.
func mount_plate():
	var plate=Node3D.new()
	plate.name="RearPlate"
	add_child(plate)
	plate.position=Vector3(0,BUMPER_HEIGHT[model]+rest_height,length_z)
	if model>=5:
		plate.position.z=[2.30,2.496,2.229,2.167][model-5]
		if model==6: plate.scale=Vector3(.87,.87,1)
	var rim=S.box(plate,Vector3(0,0,-0.021),Vector3(0.797,0.159,0.05),S.paint("#bcc6ce",0.31,0.78))
	var face=S.box(plate,Vector3.BACK*0.007,Vector3(0.781,0.144,0.009),S.paint("#061020",0.52))
	var label=S.label3(plate,BUMPER_TEXT,Vector3.BACK*0.014,0.095,Vector3.ZERO)
	label.name="Inscription"
	label.outline_size=0
	label.pixel_size=0.715/label.font.get_string_size(BUMPER_TEXT,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x
	for piece in [rim,face,label]: piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# A one-shot 4x4 texture atlas projects art onto the selected surface in the shader.
func apply_art(d):
	var atlas=SubViewport.new()
	atlas.size=Vector2i(1024,1024)
	atlas.transparent_bg=true
	atlas.disable_3d=true
	atlas.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(atlas)
	for i in 16:
		var tile=Control.new()
		tile.size=Vector2(256,256)
		tile.position=Vector2(i%4,i/4)*256
		tile.clip_contents=true
		atlas.add_child(tile)
		if i==0:
			if d.logo=="initials":
				stamp(tile,{"symbol":d.brand.left(2).to_upper(),"color":"#f4f6ff","scale":0.85})
			elif d.logo:
				stamp(tile,{"image":d.logo,"scale":0.93})
		elif i==14:
			if d.brand and d.brand!="RACE IT UP":
				stamp(tile,{"symbol":d.brand,"color":"#fbfbf6","scale":0.88},45)
		elif i==15:
			if d.name: stamp(tile,{"symbol":d.name,"color":"#ffffff","scale":0.89},25)
		else:
			for mark in d.vinyl.get(PARTS[i],[]): stamp(tile,mark)
	lacquer.set_shader_parameter("artwork",atlas.get_texture())

func stamp(tile,mark,limit=230):
	var n
	var span=mark.scale*256.0
	if mark.has("image") or Vinyl.SHAPES.has(mark.symbol):
		n=TextureRect.new()
		if mark.has("image"):
			n.texture=texture(mark.image)
		else:
			n.texture=Vinyl.icon(mark.symbol)
			n.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			n.self_modulate=Color(mark.color)
		n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	else:
		n=Label.new()
		n.text=mark.symbol
		n.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var font=preload("res://assets/russo.ttf")
		var width=font.get_string_size(n.text,HORIZONTAL_ALIGNMENT_LEFT,-1,100).x
		var px=mini(limit,roundi(span*100.0/maxf(width,116.0)))
		n.add_theme_font_override("font",font)
		n.add_theme_font_size_override("font_size",px)
		n.add_theme_color_override("font_color",Color(mark.color))
		n.add_theme_constant_override("outline_size",maxi(1,px/26))
	n.size=Vector2.ONE*span
	n.pivot_offset=n.size*0.5
	n.position=Vector2(128+mark.get("x",0)*256,128-mark.get("y",0)*256)-n.pivot_offset
	n.rotation=deg_to_rad(-mark.get("angle",0))
	if mark.get("flip",false): n.scale.x=-1
	tile.add_child(n)

func suspension(physics,motion):
	# Look through the bend and absorb body pitch independently of the belts.
	if helmet:
		helmet.rotation=Vector3(-clampf(physics.pitch,-.09,.09),
			-clampf(physics.steer_angle*.61+physics.yaw_rate*.075,-.28,.28),
			-clampf(physics.roll*.65,-.078,.078)) if motion>=1. else Vector3.ZERO
	# Cancel body tilt at each hub so a compressed outside tyre stays grounded.
	for i in wheels.size():
		var w=physics.wheels[i]
		var pivot=wheels[i][0]
		var tyre_flex=clampf(w.compression*.19,0.,radius*.037)*motion
		pivot.scale=Vector3(1.+tyre_flex/radius*.38,1.-tyre_flex/radius,1.)
		pivot.position.y=radius+(w.bump-w.compression)*motion
		if w.z<0.: pivot.rotation.y=-w.angle

static func texture(data):
	var image = Image.new()
	if image.load_png_from_buffer(Marshalls.base64_to_raw(data))!=OK: return preload("res://assets/icon.svg")
	return ImageTexture.create_from_image(image)

func lights(on,brake,indicator=0,reversing=false):
	var state=int(on)+int(brake)*2+int(reversing)*4+indicator*8
	if state==light_state: return
	light_state=state
	lacquer.set_shader_parameter("lights",on)
	lacquer.set_shader_parameter("brake",brake)
	lacquer.set_shader_parameter("reverse_lights",reversing)
	lacquer.set_shader_parameter("signal",int(indicator))
	for l in beams: l.visible=on
# At distance the original textured tyres take over, removing four spinning
# assemblies per traffic vehicle from both the camera and the mirror.
var detailed=true
func rival_pose(t,reduced):
	# Called after look_at resets the local axes each frame.
	if not reduced:
		rotate_object_local(Vector3.BACK,t.roll)
		rotate_object_local(Vector3.RIGHT,t.pitch)
	if detailed:
		for w in wheels:
			if w[2]: w[0].rotation.y=-t.steer
	if rival_revision!=t.revision:
		rival_revision=t.revision
		lacquer.set_shader_parameter("damaged",t.damaged)
		lacquer.set_shader_parameter("dents",t.dents)

func near_wheels(distance,tier):
	var close=distance<([0,29,46,62][tier]+(4 if detailed else 0))
	if detailed!=close:
		detailed=close
		lacquer.set_shader_parameter("separate_wheels",close)
		for w in wheels: w[0].visible=close
		if distant_tyres: distant_tyres.visible=not close
	return close

func roll(dz,turn):
	for w in wheels:
		w[1].rotation.x -= dz/radius
		if w[2]: w[0].rotation.y = -turn*0.28

# Click tests run on release only. Trace the actual body instead of the bounding
# box so a camera above the car can still select a door or bumper correctly.
func panel_at(origin,direction):
	var a=shell.to_local(origin)
	var ray=(shell.global_basis.inverse()*direction).normalized()
	var box=shell.mesh.get_aabb()
	if box.intersects_ray(a,ray)==null: return -1
	var faces=shell.mesh.get_faces()
	var best=INF
	var point
	var normal
	for i in range(0,faces.size(),3):
		var hit=Geometry3D.ray_intersects_triangle(a,ray,faces[i],faces[i+1],faces[i+2])
		if hit==null or a.distance_squared_to(hit)>=best: continue
		best=a.distance_squared_to(hit)
		point=hit
		normal=(faces[i+1]-faces[i]).cross(faces[i+2]-faces[i]).normalized().abs()
	if point==null: return -1
	# Mirror vehicle.gdshader's normalised panel regions in mesh space.
	var p=(point-box.get_center())/box.size*Vector3(-2,1,-2)+Vector3.UP*0.5
	if model>=5: p=point*Vector3(-1.0/Spec.WIDTH[model],1.0/height,-1.0/length_z)
	var doors=DOORS[model]
	if normal.y>0.53 and p.y>0.89: return 12
	if normal.y>0.44 and p.z<doors.x-0.04 and p.y>0.36: return 11
	if absf(p.z)>0.795 and p.y<(0.435 if p.z>0 and model==2 else 0.362): return 9 if p.z<0 else 10
	if p.z>0.67 and normal.z>normal.x and p.y<0.71: return 13
	if normal.x>normal.z and normal.x>normal.y*0.66:
		var side=int(p.x>0)
		var axle=Spec.AXLES[model]
		var tyre=Vector2((p.z-(axle.x if p.z<0 else axle.y))*length_z,p.y*height-axle.z).length()
		if tyre<axle.z: return -1
		if p.z>doors.x and p.z<doors.z and tyre>axle.z*1.11:
			return (1 if p.z<doors.y else 3)+side
		if p.y<0.055+(0.681 if model==2 else (0.589 if model==4 else 0.62)):
			return (5 if p.z<0 else 7)+side
	return 0
