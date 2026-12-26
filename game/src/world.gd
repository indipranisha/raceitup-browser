extends Node3D
const S = preload("shapes.gd")
const Car = preload("car.gd")
const GREEN = "#42ad79"
const WHITE = "#fffaf0"
const RED = "#fe4535"
const NAVY = "#163352"
const GOLD = "#ffc038"
var env = Environment.new()
var sky = ShaderMaterial.new()
var ads=preload("roadside_ads.gd").new()
var candy=preload("candy.gd").new()
var scenery = preload("landscape.gd").new()
var quality = preload("graphics.gd").new()
var blur = ColorRect.new()
var sky_tick = -1
var trim_lights = []
var studio_lights=[]
var motion = 0.0
var bank = 0.0
var pitch = 0.0
var turn = 0.0
var beacons = []
var wheels = []

func configure(preset):
	quality.configure(preset,RenderingServer.get_video_adapter_name())
	set_quality()

func set_quality():
	var q=quality.tier
	var vp=get_viewport()
	vp.scaling_3d_scale=[1.0,0.63,0.85,1.0][q]
	vp.mesh_lod_threshold=[1.0,3.5,2.0,1.0][q]
	vp.msaa_3d=[0,0,1,2][q]
	sun.shadow_enabled=q>1
	sun.directional_shadow_max_distance=60 if q==3 else 32
	RenderingServer.directional_shadow_atlas_set_size(4096 if q==3 else 2048,true)
	if is_instance_valid(mirror):
		mirror.size=[Vector2i.ZERO,Vector2i(352,96),Vector2i(448,120),Vector2i(560,150)][q]
		mirror.mesh_lod_threshold=5.0
		mirror.positional_shadow_atlas_size=0
	if is_instance_valid(rear): rear.far=100.0 if q==1 else 155.0
	cam.far=275 if q==1 else 520
	if race and not tour_view: cam.far=188 if q==1 else 240
	env.fog_sky_affect=.15 if q==1 else .08
	sky_tick=-1
	if q==1: blur.visible=false
var sun = DirectionalLight3D.new()
var cam = Camera3D.new()
var mirror
var rear
var car
var stage
var track = []
var sections = []
var track_index = -99999999
const BLOCKS=28
const BEHIND=9
const AHEAD=13
var others = []
var finish
var map = 0
var lamp = StandardMaterial3D.new()
var last = 0.0
var race = false
var tour_view
const Tour=preload("tour.gd")
var spin = 2.29
var zoom = 0.0
var rng = RandomNumberGenerator.new()
const Cabin=preload("cabin.gd")
var cockpit
var hood

func _ready():
	add_child(ads)
	add_child(cam)
	cam.near = 0.05
	cam.far = 600
	cam.current = true
	var clouds_sky = Sky.new()
	sky.shader=preload("horizon.gdshader")
	clouds_sky.radiance_size=Sky.RADIANCE_SIZE_256
	clouds_sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	blur.mouse_filter=Control.MOUSE_FILTER_IGNORE
	blur.material=ShaderMaterial.new()
	blur.material.shader=preload("speed.gdshader")
	blur.visible=false
	add_child(blur)
	blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clouds_sky.sky_material = sky
	env.sky = clouds_sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e2f3ff")
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.98
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.91
	env.adjustment_contrast = 1.03
	env.fog_enabled = true
	env.fog_density = 0.0024
	env.fog_sky_affect = 0.08
	env.fog_light_color = Color("#c7f8ff")
	cam.environment = env
	add_child(sun)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65
	sun.shadow_bias = 0.03
	lamp.albedo_color = Color("#566575")
	lamp.emission_enabled = true
	lamp.emission = Color("#ffca64")
	configure(0)

func group(parent):
	var g = Node3D.new()
	parent.add_child(g)
	return g

func reset():
	if is_instance_valid(stage): stage.free()
	stage = group(self)
	track.clear()
	sections.clear()
	track_index=-99999999
	others.clear()
	car = null
	last = 0
	rng.seed = 9182+map
	blur.visible=false
	tour_view=null
	scenery.prepare((1 if map in [5,6] else map) if race else 5,sky)
	scenery.road.set_shader_parameter("candy",map==6)
	if race and map==6:
		sky.set_shader_parameter("panorama",preload("res://assets/nature/alps_field.hdr"))
		sky.set_shader_parameter("exposure",1.36)
		sky.set_shader_parameter("rotation",.3)
	sky_tick=-1
	beacons.clear()
	wheels.clear()
	trim_lights.clear()
	studio_lights.clear()
	pitch=0.0
	bank=0.0
	zoom=0.0
	turn=0.0
	quality.reset_sample()
	if is_instance_valid(cockpit): cockpit.free()
	if is_instance_valid(hood): hood.free()

func lighting(time):
	var tick=roundi(time*8)
	if tick==sky_tick: return
	sky_tick=tick
	var light = smoothstep(0,90,time)-smoothstep(300,390,time)
	var warm = sin(light*PI)
	var arc = (time-45)*TAU/600
	sky.set_shader_parameter("phase",time)
	if race and map==6: candy.glazing.set_shader_parameter("daylight",light)
	env.fog_light_color=Color("#536982").lerp(Color("#c2d6e8"),light).lerp(Color("#ffb182"),warm*0.6)
	env.fog_density=((0.00145 if tour_view else 0.0024)+0.0012*warm) if race else 0.0002
	if race and map==6: env.fog_density*=.74
	env.ambient_light_energy=0.30+light*0.15 if race else 0.21+light*0.11
	env.ambient_light_color=Color("#91a8d9").lerp(Color("#f1f6ff"),light)
	sun.light_energy=0.12+light*0.68 if race else 0.17+light*0.29
	if tour_view:
		sun.light_energy*=.80
		env.ambient_light_energy*=.91
	sun.light_color=Color("#becfff").lerp(Color("#fff2d9"),light).lerp(Color("#ffa768"),warm)
	sun.rotation=Vector3(-0.35-0.77*absf(sin(arc)),PI*0.77+TAU*time/600,0)
	if not race:
		sun.rotation=Vector3(-0.86,0.73,0)
		for key in studio_lights: key.light_energy=0.25+light*0.78
	lamp.emission_energy_multiplier=(1-light)*1.4
	for bulb in trim_lights:
		bulb.light_energy=(1-light)*1.45
		bulb.visible=light<0.96 and quality.tier==3
	for beam in beacons:
		beam.rotation.y=sin(time*TAU/12)*0.69-PI/2
		beam.light_energy=(1-light)*4.0
	for rotor in wheels: rotor.rotation.z=time*TAU/20

func tree(o,p,kind):
	if kind==0: scenery.palm(o,p,rng)
	elif kind in [2,4]: scenery.fir(o,p,rng,kind==4)
	else: scenery.orchard(o,p,rng,kind==1)

func lighthouse(o,p):
	var beam=SpotLight3D.new()
	o.add_child(beam)
	beam.position=p+Vector3.UP*8.1
	beam.spot_angle=12
	beam.spot_range=60
	beam.rotation.x=-0.21
	beacons.append(beam)
	for i in 5:
		S.cyl(o,p+Vector3.UP*(0.75+1.5*i),1.36-i*0.11,1.5,WHITE if i%2==0 else RED,1.25-i*0.11)
	S.cyl(o,p+Vector3.UP*7.6,1.17,0.24,NAVY)
	S.cyl(o,p+Vector3.UP*8.15,0.73,0.96,lamp)
	S.cyl(o,p+Vector3.UP*9,1.15,0.85,RED,0)
	for i in 3: S.box(o,p+Vector3(0,1+3*i,1.32-0.22*i),Vector3(0.35,0.65,0.1),NAVY)

func building(o,p,kind):
	scenery.prop(o,"street_lamp_02",p+Vector3(-sign(p.x)*2.5,2.2,0),0.87,-sign(p.x)*PI/2)
	var high = rng.randf_range(6,14) if kind==3 else 3.7
	var frame=S.paint("#272e36",0.32,0.37)
	var timber=scenery.surface("dark_wood",2.0)
	S.box(o,p+Vector3(0,0.29,0),Vector3(5.2,0.58,5.2),frame)
	S.box(o,p+Vector3(0,high-0.14,0),Vector3(5.29,0.29,5.29),frame)
	S.box(o,p+Vector3(0,1.14,2.59),Vector3(1.07,2.3,0.12),timber)
	S.box(o,p+Vector3(0,2.46,2.85),Vector3(1.42,0.12,0.89),frame)
	if kind==3:
		for k in range(2,int(high),2):
			S.box(o,p+Vector3(0,k+0.49,0),Vector3(5.1,0.11,5.1),frame)
	else:
		S.box(o,p+Vector3(1.41,high+1.04,0.58),Vector3(0.52,2.18,0.53),"#8c5543")
	S.box(o,p+Vector3.UP*high/2,Vector3(5,high,5),timber if kind in [2,4] else [scenery.surface("grey_plaster",2.0),"#ab684a","#89969d","#d7cec1"][rng.randi()%4])
	S.cyl(o,p+Vector3.UP*(high+1),4.16,2,WHITE if kind==4 else "#ca5540",0,4,Vector3(0,PI/4,0))
	for row in int(high/2):
		for side in [-1,1]:
			var y=1.6+row*2
			S.box(o,p+Vector3(1.28*side,y,2.51),Vector3(1.35,1.34,0.12),"#594f48")
			S.box(o,p+Vector3(1.28*side,y,2.58),Vector3(1.16,1.16,0.08),lamp)
			S.box(o,p+Vector3(1.28*side,y,2.63),Vector3(0.052,1.17,0.05),WHITE)
			S.box(o,p+Vector3(1.28*side,y-0.61,2.59),Vector3(1.46,0.12,0.38),WHITE)
			S.box(o,p+Vector3(-sign(p.x)*2.51,y,1.28*side),Vector3(0.1,1.33,1.33),"#594f48")
			S.box(o,p+Vector3(-sign(p.x)*2.58,1.6+row*2,1.28*side),Vector3(0.1,1.1,1.1),lamp)

func chequer(o,p,wide,tall):
	for j in wide:
		for k in tall:
			S.box(o,p+Vector3(j*0.42,-k*0.42,0),Vector3(0.42,0.42,0.06),WHITE if (j+k)%2 else NAVY)

func display_car(d,selected=-1):
	if is_instance_valid(car): car.free()
	car = Car.new()
	stage.add_child(car)
	car.selected=selected
	car.build(d)
	car.rotation.y = spin

func garage(d):
	race = false
	map = 0
	reset()
	lighting(150)
	var floor_mat=scenery.surface("gravel_concrete",5.0).duplicate()
	floor_mat.albedo_color=Color("#353b43")
	floor_mat.roughness=0.42
	S.cyl(stage,Vector3(0,-0.28,0),15,0.39,floor_mat,-1,96)
	for pair in [[4.12,-0.12,"#191d20"],[4.06,-0.107,"#ccdbe8"],[4.025,-0.10,"#1b222d"],[3.85,-0.086,S.paint("#cdd4db",0.28,0.46)],[3.83,-0.048,S.paint("#323944",0.31,0.44)]]:
		S.cyl(stage,Vector3(0,pair[1],0),pair[0],0.085,pair[2],-1,112)
	# Curved studio wall with recessed overhead strip lights and a graphite plinth.
	for i in 37:
		var a=(i-18)*PI/37
		var rot=Vector3(0,-a,0)
		var p=Vector3(sin(a)*10,2.95,-cos(a)*10)
		S.box(stage,p,Vector3(0.838,6.16,0.2),S.paint("#242d39",0.4,0.27),rot)
		for y in [0.4,3.9]:
			S.box(stage,p*Vector3(0.984,0,0.984)+Vector3.UP*y,Vector3(0.83,0.032,0.045),S.paint("#aaccf5",0.4,0.12,0.56),rot)
		if i%5==1:
			S.box(stage,p*Vector3(0.987,0.64,0.987),Vector3(0.051,2.77,0.062),S.paint("#718494",0.2,0.5),rot)
	for side in [-1,1]:
		var key=OmniLight3D.new()
		key.position=Vector3(side*3.3,3.2,-1.4)
		key.light_color=Color("#deefff") if side==1 else Color("#fff4de")
		key.light_energy=0.72
		key.omni_range=7
		stage.add_child(key)
		studio_lights.append(key)
	S.batch(stage)
	display_car(d)
	showroom(false)

func showroom(edit,roof=false):
	var edit_dist = 9.5+maxf(0,car.length_z-2.1)*3.4
	var offset = (1.94*edit_dist/9.5 if not roof else 1.58) if edit else 0.0
	cam.fov = 32
	cam.position = Vector3(offset,9.6,0.2) if roof else Vector3(offset,2.18,edit_dist if edit else 8.25+maxf(0,car.length_z-2.1)*2.4)
	cam.look_at(Vector3(offset,(0.69+maxf(0,car.height-1.6)*0.43) if not roof else 0.0,0))
	car.rotation.y = spin

func curve(s):
	return Car.Spec.curve(s,map)
func ground(s):
	return sin(s/48.0)*[0.24,1.6,2.9,0.52,3.4,0,1.65][map]
func point(s):
	return Vector3(curve(s),ground(s),-s)
func road_at(s):
	return point(s)-point(last)
func tangent(s):
	return (point(s+1)-point(s-1)).normalized()

# Each 80 m group stays together (lake, gallery and approaches). Swap
# adjacent groups per lap. The same node can recur no closer than 24
# sections apart, outside our 23-section window in both travel directions.
static func section_id(index:int,route:int)->int:
	var lap=floori(index/float(BLOCKS))
	var slot=posmod(index,BLOCKS)
	if lap==0 or slot>=24: return slot
	var bits=(hash(Vector2i(lap,route)) & 6) | (lap & 1)
	return slot ^ 4 if bits & (1 << (slot/8)) else slot

func load_sections(index):
	if index==track_index: return
	track_index=index
	for node in sections: node.visible=false
	sections.clear()
	for slot in range(index-BEHIND,index+AHEAD+1):
		sections.append(track[section_id(slot,map)])

func street_light(o,side):
	S.cyl(o,Vector3(side*8.7,0.35,3),0.16,0.74,"#646e79")
	var bulb=SpotLight3D.new()
	o.add_child(bulb)
	trim_lights.append(bulb)
	bulb.position=Vector3(side*7.4,5.61,3)
	bulb.rotation=Vector3(-1.04,PI*0.5*side,0)
	bulb.spot_angle=58
	bulb.spot_range=11
	bulb.light_color=Color("#ffd894")
	S.cyl(o,Vector3(side*8.7,2.85,3),0.097,6,NAVY)
	S.box(o,Vector3(side*8,5.8,3),Vector3(1.5,0.14,0.22),NAVY)
	S.box(o,Vector3(side*7.45,5.68,3),Vector3(0.68,0.14,0.35),lamp)

func chunk(index):
	var o = group(stage)
	ads.place(o,map,index)
	if map==6:
		if index%2==0:
			for side in [-1,1]: street_light(o,side)
		candy.build(o,index,scenery)
		return o
	for side in [-1,1]:
		var water=(map==0 or map==2 and index in [4,5,6,7]) and side==1
		scenery.roadbed(o,side,water)
		scenery.verge(o,map,index,side,water)
		if not water:
			if map in [0,1,2]: scenery.grass(o,rng,side)
			for j in (4 if map in [2,4] else 3):
				var pos=Vector3(side*rng.randf_range(12.2,20.0),0,rng.randf_range(-9.5,9.5))
				if (map==3 and j==0) or (j==1 and index%4==2 and map not in [2,3]):
					pos.z=-4
					pos.x=side*13.6
					building(o,pos,map)
				elif absf(pos.z)>2.5 or index%4!=0:
					tree(o,pos,map)
		if index%2==0: street_light(o,side)
	if map==0 and index in [6,9,14,17]:
		var p = Vector3(21,-0.01,1)
		S.oval(o,p,Vector3(1.9,0.55,0.77),RED)
		S.cyl(o,p+Vector3.UP*2.65,0.058,5.5,NAVY)
		for j in 12:
			var width = 2.6-j*0.21
			S.box(o,p+Vector3(width/2,0.9+j*0.37,0),Vector3(width,0.38,0.06),GOLD if j in [2,3] else WHITE)
	if map==0 and index in [3,12]:
		for j in 3:
			var p=Vector3(-10.8,0.92,j*3.35-3)
			S.box(o,p,Vector3(2.3,1.97,2.7),["#799db3","#d49d57","#6da88f"][j])
			S.box(o,p+Vector3(1.16,0,0),Vector3(0.06,1.86,1.26),WHITE)
			S.cyl(o,p+Vector3.UP*1.42,2.16,0.99,WHITE,0,4,Vector3(0,PI/4,0))
	if map==3 and index in [3,13]:
		S.box(o,Vector3(11,3.5,0),Vector3(5.2,0.25,17),NAVY)
		for j in [-1,1]:
			S.box(o,Vector3(12,1.7,j*7),Vector3(0.26,3.7,0.26),NAVY)
		S.box(o,Vector3(10.7,1.3,0),Vector3(1.9,2.45,12),RED)
		for j in 9: S.box(o,Vector3(9.73,1.74,j*1.27-5),Vector3(0.1,1.15,1.0),lamp)
	if map==4 and index in [4,5]:
		S.box(o,Vector3(0,6.4,0),Vector3(18.5,0.5,20.15),"#795543")
		S.box(o,Vector3(0,6.81,0),Vector3(18.7,0.34,20.15),WHITE)
		for side in [-1,1]:
			for j in 4:
				S.box(o,Vector3(side*8.42,3.1,j*5-7.5),Vector3(0.45,6.4,0.51),"#694e3e")
				S.box(o,Vector3(side*7.8,6,j*5-7.5),Vector3(0.48,0.12,0.96),lamp)
	if map==1 and index in [6,14]:
		for side in [-1,1]:
			S.box(o,Vector3(side*8,0.9,0),Vector3(0.46,0.38,20),"#904028")
			for j in 5: S.box(o,Vector3(side*8,0.56,j*4-8),Vector3(0.32,1.6,0.32),"#b86838")
	if map==2 and index==10:
		S.cyl(o,Vector3(-15,4,0),0.55,8,"#755441")
		S.cyl(o,Vector3(-15,8.6,0),2.15,1.4,lamp)
		S.cyl(o,Vector3(-15,10.1,0),2.55,1.9,RED,0)
	if map==3 and index==6:
		S.box(o,Vector3(11.3,7.5,-4),Vector3(3.2,15,3.2),RED)
		S.cyl(o,Vector3(11.3,12.7,-2.35),1.31,0.1,WHITE,-1,24,Vector3(PI/2,0,0))
		for ang in [-0.9,0.6]:
			S.box(o,Vector3(11.3+sin(ang)*0.43,12.7+cos(ang)*0.43,-2.26),Vector3(0.09,0.93,0.1),NAVY,Vector3(0,0,-ang))
		S.cyl(o,Vector3(11.3,16.4,-4),2.5,3,NAVY,0,4,Vector3(0,PI/4,0))
	if map==4 and index==7:
		S.box(o,Vector3(0,11,0),Vector3(62,0.12,0.12),NAVY)
		for j in [-1,1]:
			S.box(o,Vector3(j*8,9.4,0),Vector3(0.09,3,0.09),NAVY)
			S.box(o,Vector3(j*8,8.3,0),Vector3(2.6,2.28,2),RED)
			S.box(o,Vector3(j*8,8.67,0),Vector3(2.64,1.1,2.04),NAVY)
	if index%8==4:
		var p = Vector3(-12,0,1)
		match map:
			0: lighthouse(o,p)
			1:
				S.cyl(o,p+Vector3.UP*3,1.7,6,WHITE,1.05)
				var rotor=group(o)
				wheels.append(rotor)
				rotor.position=p+Vector3(0,5.4,1.45)
				for a in [0.0,PI/2]: S.box(rotor,Vector3.ZERO,Vector3(0.48,7,0.16),RED,Vector3(0,0,a))
			2,4:
				for side in [-1,1]: S.box(o,Vector3(side*8,3,0),Vector3(0.6,6,1),scenery.surface("dark_wood",3))
				S.box(o,Vector3(0,6.3,0),Vector3(17,0.84,1),scenery.surface("dark_wood",4))
				if map==4: S.box(o,Vector3(0,6.78,0),Vector3(17.2,0.21,1.1),WHITE)
			3:
				for j in 4:
					S.oval(o,Vector3(10+j*1.5,10+sin(j*4)*3,j*2),Vector3(1.44,1.8,1.44),[RED,WHITE,GOLD,"#8c66fb"][j])
	S.batch(o)
	return o

func driving(d,run,viewport):
	race = true
	map = run.route
	reset()
	display_car(d)
	if run.tour:
		tour_view=preload("tour_view.gd").new()
		tour_view.build(self,run)
	for j in (0 if run.tour else BLOCKS):
		var piece=chunk(j)
		piece.visible=false
		track.append(piece)
	for j in run.traffic.size():
		var ai = Car.new()
		stage.add_child(ai)
		ai.build(Car.design(run.traffic[j].model),true)
		others.append(ai)
	finish = group(stage)
	chequer(finish,Vector3(-7.98,6.4,0),39,3)
	for side in [-1,1]: S.box(finish,Vector3(side*8,3,0),Vector3(0.4,6,0.4),GOLD)
	for i in 36:
		for row in 2:
			S.box(finish,Vector3((i-17.5)*.4,.044,row*.4-.2),Vector3(.4,.014,.4),WHITE if (row+i)%2 else NAVY)
	S.batch(finish)
	mirror = viewport
	rear = Camera3D.new()
	rear.environment = env
	rear.set_cull_mask_value(2,false)
	cockpit=Cabin.new()
	cam.add_child(cockpit)
	cockpit.build(d)
	hood=Cabin.bonnet(cam,car)
	rear.fov = 32
	rear.far = 240
	mirror.add_child(rear)
	mirror.world_3d = get_viewport().world_3d
	configure(run.opts.graphics)
	draw_race(run,run.opts.view,0)

func draw_race(r,view,dt):
	if quality.sample(dt): set_quality()
	mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS if r.opts.mirror and quality.mirror_tick(dt) else SubViewport.UPDATE_DISABLED
	# Interpolate between collision-checked poses. Never predict through a bumper.
	var fraction=Engine.get_physics_interpolation_fraction() if dt>0 and not r.recovery and not r.start and not r.finished else 1.0
	var pos=lerpf(r.prev_distance,r.distance,fraction)
	var dz=pos-last
	last=pos
	var lateral=lerpf(r.prev_x,r.x,fraction)
	var tangent_now=Vector3.FORWARD if r.tour else tangent(last)
	lighting(r.world/60.0)
	var origin_point=Vector3(lateral,0,0)
	if r.tour:
		var tour=r.tour
		tour_view.draw(r,quality.tier)
		var spot=tour.before.lerp(tour.pos,fraction)
		var heading=Tour.facing(lerp_angle(tour.old_yaw,tour.yaw,fraction))
		origin_point=Tour.point(spot)+Vector3.UP*.14
		tangent_now=(Tour.point(spot+heading)-Tour.point(spot-heading)).normalized()
		for i in others.size():
			var t=r.traffic[i]
			var n=others[i]
			n.visible=t.pos.distance_squared_to(spot)<38000
			if not n.visible: continue
			if n.plate_number!=t.number: n.set_plate(t)
			var point_now=t.before.lerp(t.pos,fraction)
			n.position=Tour.point(point_now)+Vector3.UP*.15
			n.look_at(Tour.point(point_now+Tour.facing(t.orbit)*signf(t.v))+Vector3.UP*.15)
			if n.near_wheels(t.pos.distance_to(spot),quality.tier) and not r.recovery and not r.start: n.roll(absf(t.v)*dt,0)
			n.lights(r.lamps or r.world<2700 or r.world>=20700,false)
	else:
		var idx=floori(last/20.0)
		var origin=point(last)
		load_sections(idx)
		# Keep the chase camera and nearby roadside props covered when reversing.
		var ahead = 186.0 if quality.tier==1 else 240.0
		var behind = ahead if r.opts.mirror else 40.0
		for j in sections.size():
			var mid=(idx+j-BEHIND)*20.0
			var node=sections[j]
			node.visible = mid >= last-behind and mid < last+ahead
			if not node.visible: continue
			var a=point(mid-10)
			var b=point(mid+10)
			# The basis shares each join exactly, including on hills and through bends.
			node.transform=Transform3D(Basis(Vector3.RIGHT,Vector3.UP,(a-b)/20.0),(a+b)*0.5-origin)
		if map==6: candy.animate(r.world/60.0)
		for i in others.size():
			var t = r.traffic[i]
			var n = others[i]
			n.visible = absf(t.d)<152 and (r.opts.mirror or t.d > -20)
			if not n.visible: continue
			if n.plate_number!=t.number: n.set_plate(t)
			var offset=lerpf(t.get("old_d",t.d),t.d,fraction)
			n.position = road_at(last+offset)+Vector3(lerpf(t.get("old_x",t.x),t.x,fraction),0.018,0)
			n.look_at(n.position+tangent(last+offset)*(1 if t.v>=0 else -1))
			if n.near_wheels(absf(offset),quality.tier) and not r.recovery and not r.start: n.roll(absf(t.get("velocity",t.v))*dt,clampf((t.x-t.get("old_x",t.x))*20,-1,1)*signf(t.v))
			n.lights(r.lamps or r.world<2700 or r.world>=20700,absf(t.get("velocity",t.v))<absf(t.v)*0.8,r.indicator(t))
	var ease=1.0-exp(-dt*14)
	turn=lerpf(turn,r.direction,ease)
	var accel=clampf((r.base-r.previous_base)*60.0,-52,28) if not r.recovery else 0.0
	pitch=lerpf(pitch,accel*0.00036,1-exp(-dt*5))
	bank=lerpf(bank,turn*0.025,ease)
	car.position=origin_point+Vector3.UP*.013
	car.look_at(car.position+tangent_now)
	if not r.tour: car.rotate_object_local(Vector3.UP,-r.direction*Car.Spec.STEER_YAW)
	car.rotate_object_local(Vector3.BACK,-bank)
	car.rotate_object_local(Vector3.RIGHT,pitch)
	car.roll(dz,r.steer)
	car.suspension(dt,pitch,bank)
	car.lights(r.lamps,r.braking,0,r.speed<0)
	for item in car.get_children():
		if item is Node3D and item not in car.beams and item not in car.exhaust: item.visible = view==0
	car.afterburn(r.boost_power if view==0 and not r.recovery else 0.,r.elapsed,r.opts.reduced)
	var protection=r.protection_strength()
	car.lacquer.set_shader_parameter("protection",protection)
	if view==2 and car.model!=4:
		hood.get_child(0).material_override.set_shader_parameter("protection",protection)
	finish.visible = not r.roam and r.finish_m-last<175.0
	if finish.visible:
		# All selectable finishes lie at a section centre. Follow the
		# same chord as the asphalt so the stripe sits flush on bends.
		var a=point(r.finish_m-10)
		var b=point(r.finish_m+10)
		finish.transform=Transform3D(Basis(Vector3.RIGHT,Vector3.UP,(a-b)/20.0),(a+b)*.5-point(last))
	var eye=origin_point
	motion=clampf(absf(r.speed)/90.0,0,1)
	blur.visible=dt>0 and quality.tier>1 and not r.opts.reduced and r.opts.blur and motion>0.16 and not r.recovery and not r.start
	if blur.visible:
		blur.material.set_shader_parameter("amount",smoothstep(.16,1.,motion)*.043+(.168*r.boost_power*smoothstep(.16,.56,motion)))
		blur.material.set_shader_parameter("turn",turn)
		blur.material.set_shader_parameter("camera",view)
	var high = [2.45+(car.height-1.48)*0.73,car.height-0.13,car.hood+0.30,0.56][view]
	var back = [7.12+car.length_z-2.04,0.12,-car.length_z*0.36,-car.length_z+0.06][view]
	if r.tour and view==0:
		high+=.52
		back+=.42
	cam.position = eye+(-tangent_now*back if r.tour else road_at(last-back))+Vector3.UP*high
	cam.look_at(eye+Vector3.UP*[(1.45 if r.tour else .22),0.92,0.66,0.64][view]+tangent_now*(9 if view==0 else 16))
	zoom = move_toward(zoom,(motion*6.0+(7.0*r.boost_power)) if not r.opts.reduced else 0,dt*19)
	cam.fov = [64 if r.tour else 55,68,65,70][view]+zoom
	cockpit.visible=view==1
	hood.visible=view==2
	if view==2: hood.rotation.x=pitch*0.72
	if view==1:
		cockpit.scale=Vector3.ONE
		var factor=tan(deg_to_rad(cam.fov*0.5))/tan(deg_to_rad(34.0))
		cockpit.scale=Vector3(factor,factor,1.0)
		cockpit.drive(r,dt)
	if not r.opts.mirror: return
	rear.position = eye+(-tangent_now*(car.length_z+.13) if r.tour else road_at(last-car.length_z-.13))+Vector3.UP*1.52
	rear.look_at(rear.position-tangent_now*15-Vector3.UP*0.65)
