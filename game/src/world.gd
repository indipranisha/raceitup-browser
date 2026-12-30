extends Node3D
const Handling=preload("handling.gd")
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
var sparks
var trim_lights = []
var studio_lights=[]
var motion = 0.0
var bank = 0.0
var dent_revision=-1
var exterior_visible=null
var pitch = 0.0
var turn = 0.0
var routes

func configure(preset):
	quality.configure(preset,RenderingServer.get_video_adapter_name())
	set_quality()

func set_quality():
	var q=quality.tier
	if race and is_instance_valid(car): car.set_cabin_detail(q>1)
	var vp=get_viewport()
	vp.scaling_3d_scale=.5 if quality.economy else [1.0,0.63,0.85,1.0][q]
	blur.material.set_shader_parameter("balanced",q==2)
	vp.mesh_lod_threshold=[1.0,3.5,2.0,1.0][q]
	vp.msaa_3d=[0,0,1,2][q]
	sun.shadow_enabled=q>1
	sun.directional_shadow_max_distance=60 if q==3 else 32
	RenderingServer.directional_shadow_atlas_set_size(4096 if q==3 else 2048,true)
	if is_instance_valid(mirror):
		mirror.size=Vector2i(272,74) if quality.economy else [Vector2i.ZERO,Vector2i(352,96),Vector2i(448,120),Vector2i(560,150)][q]
		mirror.mesh_lod_threshold=5.0
		mirror.positional_shadow_atlas_size=0
	if is_instance_valid(rear): rear.far=78. if quality.economy else (100.0 if q==1 else 155.0)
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
var pickup_view
var track = []
var boards = {}
var sections = []
# A road section keeps the same shape until the 20 m window moves.
# Cache its world transform once and only translate it for the moving camera.
var section_shapes: Array[Transform3D] = []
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
	boards.clear()
	sections.clear()
	section_shapes.clear()
	track_index=-99999999
	others.clear()
	car = null
	last = 0
	rng.seed = 9182+map
	blur.visible=false
	tour_view=null
	scenery.prepare((1 if map in [5,6,7] else map) if race else 5,sky)
	scenery.road.set_shader_parameter("candy",map==6)
	if race and map==7:
		sky.set_shader_parameter("panorama",preload("res://assets/nature/ingwe_beach_sunny.hdr"))
		sky.set_shader_parameter("exposure",3.4)
		sky.set_shader_parameter("rotation",.83)
	if race and map==6:
		sky.set_shader_parameter("panorama",preload("res://assets/nature/alps_field.hdr"))
		sky.set_shader_parameter("exposure",1.36)
		sky.set_shader_parameter("rotation",.3)
	sky_tick=-1
	scenery.road.set_shader_parameter("route",map)
	routes=preload("routes.gd").new(map,scenery,lamp,sky) if race and map not in [5,6] else null
	trim_lights.clear()
	studio_lights.clear()
	pitch=0.0
	bank=0.0
	dent_revision=-1
	exterior_visible=null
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
	if race:
		car.lacquer.set_shader_parameter("night_fill",1.-light)
		for other in others: other.lacquer.set_shader_parameter("night_fill",1.-light)
		if car.model!=4:
			hood.get_child(0).material_override.set_shader_parameter("night_fill",1.-light)
	if race and map==6: candy.glazing.set_shader_parameter("daylight",light)
	env.fog_light_color=Color("#536982").lerp(Color("#c2d6e8"),light).lerp(Color("#ffb182"),warm*0.6)
	env.fog_density=((0.00145 if tour_view else 0.0024)+0.0012*warm) if race else 0.0002
	if race and map==6: env.fog_density*=.74
	if race and map in [1,2,4]:
		var haze=warm*(.31 if map==1 else .57)
		env.fog_density*=1.+haze
		env.fog_light_color=env.fog_light_color.lerp(Color("#bbcfd8"),haze*.52)
	if routes:
		routes.light(light)
		env.fog_density*=[.74,.89,.97,.81,1.22,1.,1.,.69][map]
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

func tree(o,p,kind):
	if kind==0: scenery.palm(o,p,rng)
	elif kind in [2,4]: scenery.fir(o,p,rng,kind==4)
	else: scenery.orchard(o,p,rng,kind==1)

func chequer(o,p,wide,tall):
	for j in wide:
		for k in tall:
			S.box(o,p+Vector3(j*0.42,-k*0.42,0),Vector3(0.42,0.42,0.06),WHITE if (j+k)%2 else NAVY)

func display_car(d,selected=-1):
	if is_instance_valid(car): car.free()
	if d==null:
		car=null
		return
	car = Car.new()
	stage.add_child(car)
	car.selected=selected
	car.build(d,false,not race or quality.tier>1)
	if car.lacquer.next_pass: car.lacquer.next_pass.set_shader_parameter("showroom",not race)
	car.lacquer.set_shader_parameter("showroom",not race)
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
	if not car:
		# Empty podium while the browser downloads the selected model.
		cam.fov=32
		cam.position=Vector3(0,2.18,8.25)
		cam.look_at(Vector3(0,0.69,0))
		return
	var edit_dist = 9.5+maxf(0,car.length_z-2.1)*3.4
	var offset = (1.94*edit_dist/9.5 if not roof else 1.58) if edit else 0.0
	cam.fov = 32
	cam.position = Vector3(offset,9.6,0.2) if roof else Vector3(offset,2.18,edit_dist if edit else 8.25+maxf(0,car.length_z-2.1)*2.4)
	cam.look_at(Vector3(offset,(0.69+maxf(0,car.height-1.6)*0.43) if not roof else 0.0,0))
	car.rotation.y = spin

func curve(s):
	return Car.Spec.curve(s,map)
func ground(s):
	return sin(s/48.0)*Handling.ELEVATION[map]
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

func add_section(slot:int,front:bool):
	var a=point(slot*20.-10.)
	var b=point(slot*20.+10.)
	var shape=Transform3D(Basis(Vector3.RIGHT,Vector3.UP,(a-b)/20.),(a+b)*.5)
	var piece=track[section_id(slot,map)]
	if boards.has(piece):
		ads.set_art(boards[piece],map+ads.road_slot(slot),posmod(slot,4)==3)
	if front:
		sections.push_front(piece)
		section_shapes.push_front(shape)
	else:
		sections.append(piece)
		section_shapes.append(shape)

func load_sections(index):
	if index==track_index: return
	# Reuse the overlapping 22 sections without hiding and showing their
	# scenery subtrees. A jump or a new drive still builds the full window.
	if not sections.is_empty() and index==track_index+1:
		sections.pop_front().visible=false
		section_shapes.pop_front()
		add_section(index+AHEAD,false)
	elif not sections.is_empty() and index==track_index-1:
		sections.pop_back().visible=false
		section_shapes.pop_back()
		add_section(index-BEHIND,true)
	else:
		for node in sections: node.visible=false
		sections.clear()
		section_shapes.clear()
		for slot in range(index-BEHIND,index+AHEAD+1):
			add_section(slot,false)
	track_index=index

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
	if index%2==1 and not ads.selected.is_empty():
		boards[o]=ads.place(o,map,index,map+ads.road_slot(index))
	if index%2==0 and not (map==4 and index in [6,18]) and not (map==7 and index in [2,16]):
		for side in [-1,1]: street_light(o,side)
	if map==6: candy.build(o,index,scenery)
	else: routes.build(o,index)
	return o

func driving(d,run,viewport,progress=Callable()):
	race = true
	map = run.route
	reset()
	quality.configure(run.opts.graphics,RenderingServer.get_video_adapter_name())
	display_car(d)
	sparks=preload("sparks.gd").new()
	stage.add_child(sparks)
	pickup_view=preload("pickup_view.gd").new()
	stage.add_child(pickup_view)
	pickup_view.build(map,run.entrant>=0)
	if run.tour:
		tour_view=preload("tour_view.gd").new()
		tour_view.build(self,run)
	var blocks=0 if run.tour else BLOCKS
	var steps=blocks+run.traffic.size()+1
	for j in blocks:
		var piece=chunk(j)
		piece.visible=false
		track.append(piece)
		if progress.is_valid():
			progress.call(float(j+1)/steps)
			await get_tree().process_frame
	for j in run.traffic.size():
		var ai = Car.new()
		stage.add_child(ai)
		var design=Car.design(run.traffic[j].model)
		if run.entrant>=0:
			design.body=run.traffic[j].color
			design.stripes=j%2==0
		ai.build(design,true)
		others.append(ai)
		if progress.is_valid():
			ai.visible=false
			progress.call(float(blocks+j+1)/steps)
			await get_tree().process_frame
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
	set_quality()
	draw_race(run,run.opts.view,0)
	if progress.is_valid():
		progress.call(1.0)
		await RenderingServer.frame_post_draw

func draw_race(r,view,dt):
	if quality.sample(dt): set_quality()
	var refresh=quality.mirror_tick(dt,r.opts.mirror)
	mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS if refresh else SubViewport.UPDATE_DISABLED
	# Interpolate between collision-checked poses. Never predict through a bumper.
	var fraction=Engine.get_physics_interpolation_fraction() if dt>0 and not r.recovery and not r.start and not r.finished else 1.0
	var pos=lerpf(r.prev_distance,r.distance,fraction)
	var dz=pos-last
	last=pos
	var lateral=lerpf(r.prev_x,r.x,fraction)
	var tangent_now=Vector3.FORWARD if r.tour else tangent(last)
	lighting(r.world/60.0)
	var physics=r.chassis
	pickup_view.sync(self,r)
	var origin_point=Vector3(lateral,lateral*physics.camber,0)
	if r.tour:
		var tour=r.tour
		tour_view.draw(r,quality.tier)
		var spot=tour.before.lerp(tour.pos,fraction)
		var heading=Tour.facing(lerp_angle(tour.old_yaw,tour.yaw,fraction))
		var offset=spot.length()-Tour.lane(spot)
		origin_point=Tour.point(spot)+Vector3.UP*(.14+(.009*offset if absf(offset)<8.15 else 0.))
		tangent_now=(Tour.point(spot+heading)-Tour.point(spot-heading)).normalized()
		for i in others.size():
			var t=r.traffic[i]
			var n=others[i]
			n.visible=not t.get("hidden",false) and not t.get("blink_off",false) and t.pos.distance_squared_to(spot)<38000
			if not n.visible: continue
			if n.plate_number!=t.number: n.set_plate(t)
			if r.entrant>=0:
				n.lacquer.set_shader_parameter("protection",t.shield)
			var point_now=t.before.lerp(t.pos,fraction)
			n.position=Tour.point(point_now)+Vector3.UP*(.15+.009*(point_now.length()-Tour.R))
			n.look_at(n.position+Tour.point(point_now+Tour.facing(t.orbit)*(1. if r.entrant>=0 else signf(t.v)))-Tour.point(point_now))
			if t.has("twist"): n.rotate_object_local(Vector3.UP,-t.twist)
			if n.near_wheels(t.pos.distance_to(spot),quality.tier) and not r.recovery and not r.start: n.roll(absf(t.get("velocity",t.v))*dt,0)
			if r.entrant>=0: n.rival_pose(t,r.opts.reduced)
			n.lights(r.lamps or r.world<2700 or r.world>=20700,t.get("brake",false),r.indicator(t) if r.entrant>=0 else 0)
	else:
		scenery.road.set_shader_parameter("travel",fposmod(last,200.))
		scenery.road.set_shader_parameter("phase",Vector2(fposmod(last/58.,TAU),fposmod(last/103.,TAU)))
		var idx=floori(last/20.0)
		var origin=point(last)
		load_sections(idx)
		# The mirror keeps its last texture between refreshes. Don't transform
		# distant rear scenery on frames that only render the front camera.
		var ahead=186. if quality.tier==1 else 240.
		var behind=rear.far+14. if refresh else 40.
		for j in sections.size():
			var mid=(idx+j-BEHIND)*20.0
			var node=sections[j]
			node.visible=mid>=last-behind and mid<last+ahead
			if not node.visible: continue
			node.transform=section_shapes[j].translated(-origin)
		if map==6: candy.animate(r.world/60.0)
		else: routes.animate(r.world/60.,r.opts.reduced,quality.tier)
		for i in others.size():
			var t = r.traffic[i]
			var n = others[i]
			var offset=lerpf(t.get("old_d",t.d),t.d,fraction)
			n.visible = not t.get("hidden",false) and not t.get("blink_off",false) and offset<152. and offset> -behind
			if not n.visible: continue
			if n.plate_number!=t.number: n.set_plate(t)
			if r.entrant>=0:
				n.lacquer.set_shader_parameter("protection",t.shield)
			var lane_x=lerpf(t.get("old_x",t.x),t.x,fraction)
			var slope=Handling.crossfall(last+offset,map)
			n.position = point(last+offset)-origin+Vector3(lane_x,.018+lane_x*slope,0)
			n.look_at(n.position+tangent(last+offset)*(1 if t.v>=0 else -1))
			if t.has("twist"): n.rotate_object_local(Vector3.UP,-t.twist)
			n.rotate_object_local(Vector3.BACK,slope*signf(t.v))
			if n.near_wheels(absf(offset),quality.tier) and not r.recovery and not r.start: n.roll(absf(t.get("velocity",t.v))*dt,clampf((t.x-t.get("old_x",t.x))*20,-1,1)*signf(t.v))
			if r.entrant>=0: n.rival_pose(t,r.opts.reduced)
			n.lights(r.lamps or r.world<2700 or r.world>=20700,t.get("brake",false) or absf(t.get("velocity",t.v))<absf(t.v)*0.8,r.indicator(t))
	var ease=1.0-exp(-dt*14)
	turn=lerpf(turn,r.direction,ease)
	var movement=.4 if r.opts.reduced else 1.
	pitch=physics.pitch*movement
	bank=physics.camber+physics.roll*movement
	car.position=origin_point+Vector3.UP*(.013+physics.heave*movement)
	car.look_at(car.position+tangent_now)
	var heading_offset=physics.yaw+(0. if r.tour else r.direction*Car.Spec.STEER_YAW)
	car.rotate_object_local(Vector3.UP,-heading_offset)
	car.rotate_object_local(Vector3.BACK,bank)
	car.rotate_object_local(Vector3.RIGHT,pitch)
	if dent_revision!=physics.revision:
		dent_revision=physics.revision
		var damaged=r.health<100
		car.lacquer.set_shader_parameter("damaged",damaged)
		car.lacquer.set_shader_parameter("dents",physics.dents)
		if car.model!=4:
			var bonnet=hood.get_child(0).material_override
			bonnet.set_shader_parameter("damaged",damaged)
			bonnet.set_shader_parameter("dents",physics.dents)
	sparks.draw_contact(r,car.transform,quality.tier)
	car.roll(dz*(1.+physics.spin),r.steer)
	if physics.sampled: car.suspension(physics,movement)
	car.lights(r.lamps,r.braking,0,r.speed<0)
	# Blink all exterior geometry together, leaving the road illumination alone.
	var exterior=view in [0,4]
	var show_car=exterior and not r.shield_blink_off()
	if show_car!=exterior_visible:
		exterior_visible=show_car
		for item in car.get_children():
			if item is Node3D and item not in car.beams and item not in car.exhaust: item.visible = show_car
	car.afterburn(r.boost_power if show_car and not r.recovery else 0.,r.elapsed,r.opts.reduced)
	var protection=r.protection_strength()
	if exterior or (view==2 and car.model!=4):
		var paint=car.lacquer if exterior else hood.get_child(0).material_override
		paint.set_shader_parameter("protection",protection)
	elif view==2:
		hood.get_child(0).material_override.emission_energy_multiplier=protection*.75
	finish.visible = not r.roam and r.finish_m-last<175.0
	if r.tour and r.entrant>=0:
		finish.visible=absf(wrapf(last,-r.finish_m*.5,r.finish_m*.5))<175.
		finish.position=Tour.point(Tour.radial(0.)*Tour.R)+Vector3.UP*.14
		finish.rotation.z=.009
	elif finish.visible:
		# All selectable finishes lie at a section centre. Follow the
		# same chord as the asphalt so the stripe sits flush on bends.
		var a=point(r.finish_m-10)
		var b=point(r.finish_m+10)
		var cross_axis=Vector3(1.,Handling.crossfall(r.finish_m,map),0.)
		finish.transform=Transform3D(Basis(cross_axis,Vector3.UP,(a-b)/20.0),(a+b)*.5-point(last))
	var eye=origin_point
	motion=clampf(absf(r.speed)/90.0,0,1)
	blur.visible=dt>0 and quality.tier>1 and not r.opts.reduced and r.opts.blur and motion>0.16 and not r.recovery and not r.start
	if blur.visible:
		blur.material.set_shader_parameter("amount",smoothstep(.16,1.,motion)*.043+(.168*r.boost_power*smoothstep(.16,.56,motion)))
		blur.material.set_shader_parameter("turn",turn)
		blur.material.set_shader_parameter("camera",0 if exterior else view)
	var high = [2.45+(car.height-1.48)*0.73,car.height-0.13,car.hood+0.30,0.56,4.38+.52*(car.height-1.48)][view]
	var back = [7.12+car.length_z-2.04,0.12,-car.length_z*0.36,-car.length_z+0.06,9.55+car.length_z][view]
	if r.tour and exterior:
		high+=.52
		back+=.42
	cam.position = eye+(-tangent_now*back if r.tour else road_at(last-back))+Vector3.UP*high
	cam.look_at(eye+Vector3.UP*[(1.45 if r.tour else .22),0.92,0.66,0.64,.48][view]+tangent_now*(9 if view==0 else 16))
	zoom = move_toward(zoom,(motion*6.0+(7.0*r.boost_power)) if not r.opts.reduced else 0,dt*19)
	cam.fov = [64 if r.tour else 55,68,65,70,62][view]+zoom
	cockpit.visible=view==1
	hood.visible=view==2
	if view==2: hood.rotation.x=pitch*0.72
	if view==1:
		var factor=tan(deg_to_rad(cam.fov*0.5))/tan(deg_to_rad(34.0))
		cockpit.scale=Vector3(factor,factor,1.0)
		cockpit.drive(r,dt)
	if not refresh: return
	rear.position = eye+(-tangent_now*(car.length_z+.13) if r.tour else road_at(last-car.length_z-.13))+Vector3.UP*1.52
	rear.look_at(rear.position-tangent_now*15-Vector3.UP*0.65)
