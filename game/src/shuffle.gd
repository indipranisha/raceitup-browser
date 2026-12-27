extends Control
const UI=preload("ui.gd")
const Car=preload("car.gd")
const Run=preload("run.gd")
const VIEWS=Run.VIEWS
const DURATION=5.0
const END=6.23
signal chosen(slot,view,route,clock)
var deck=[]
var previews=[]
var shots=[]
var cars
var title
var line
var status
var ready_label
var reduced=false
var elapsed=0.0
var slot=-1
var view=-1
var route=0
var clock=0
var rng=RandomNumberGenerator.new()
var locked=false
var began=0
var next=0.0
var interval=0.0
var changes=0
var sound
var started=false

func build(ui,garage,environment,quiet,sound_node,seed_value):
	cars=garage
	reduced=quiet
	sound=sound_node
	rng.seed=seed_value
	route=Run.COURSES[rng.randi_range(0,Run.COURSES.size()-1)]
	clock=rng.randi_range(0,35999)
	size=Vector2(1280,720)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var back=ui.panel(0,0,1280,720,"#061426ed",0)
	back.reparent(self,false)
	title=ui.text("Random Free Roam",140,35,1000,85,48)
	title.reparent(self,false)
	status=ui.text("Picking your car and view",140,117,1000,50,24,"#a6c7e9")
	status.reparent(self,false)
	for j in VIEWS.size(): shots.append(load("res://assets/camera%d.jpg"%j))
	for i in 2:
		var stack=Control.new()
		add_child(stack)
		stack.size=Vector2(428,332)
		stack.pivot_offset=stack.size/2
		var accent=["#ffbf56","#42e2cd"][i]
		for j in [2,1,0]:
			var bg=ui.panel(0,0,428,332,["#142942","#233e62","#1b324c"][j],25)
			bg.reparent(stack,false)
			bg.pivot_offset=stack.size/2
			bg.rotation=deg_to_rad(j*(3.2 if i else -3.2))
			bg.position.y=-6*j
			var skin=bg.get_theme_stylebox("panel")
			skin.set_border_width_all(3 if not j else 1)
			skin.border_color=Color(accent if j==0 else "#526c87")
		var kind=ui.text(["YOUR CAR","YOUR VIEW"][i],10,11,408,38,19,accent)
		kind.reparent(stack,false)
		var frame=ui.panel(19,53,390,202,"#263d56",14)
		frame.reparent(stack,false)
		frame.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
		var image=TextureRect.new()
		frame.add_child(image)
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.size=frame.size
		image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var caption=ui.text("",7,260,414,62,32)
		caption.reparent(stack,false)
		deck.append({"root":stack,"image":image,"caption":caption})
	var bar=ui.panel(361,617,558,10,"#2a496b",5)
	bar.reparent(self,false)
	line=ui.panel(361,617,1,10,"#5de8c9",5)
	line.reparent(self,false)
	ready_label=ui.text("",277,538,726,59,26,"#f4cc78")
	ready_label.reparent(self,false)
	for d in cars:
		var vp=SubViewport.new()
		vp.own_world_3d=true
		# Nine previews are prepared together for cards displayed at 390 by 202.
		if ui.touch_web:
			vp.size=Vector2i(390,202)
		else:
			vp.size=Vector2i(624,324)
			vp.msaa_3d=Viewport.MSAA_2X if not quiet else Viewport.MSAA_DISABLED
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE
		add_child(vp)
		var cam=Camera3D.new()
		vp.add_child(cam)
		cam.environment=environment.duplicate()
		cam.environment.background_mode=Environment.BG_COLOR
		cam.environment.background_color=Color("#425368")
		var ground=PlaneMesh.new()
		ground.size=Vector2(40,40)
		var floor_panel=MeshInstance3D.new()
		floor_panel.mesh=ground
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("#546078")
		floor_panel.material_override=mat
		vp.add_child(floor_panel)
		var car=Car.new()
		vp.add_child(car)
		car.build(d)
		car.rotation.y=2.27
		var sun=DirectionalLight3D.new()
		vp.add_child(sun)
		sun.rotation=Vector3(-0.83,0.67,0)
		sun.light_energy=0.64
		cam.position=Vector3(0,2.46,7.42+(car.length_z-2.04)*3.62)
		cam.fov=24
		cam.look_at(Vector3(0,car.height*0.48,0))
		previews.append(vp.get_texture())
	shuffle_once()
	animate()
	# Start timing once the first preview is on screen.
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	began=Time.get_ticks_usec()
	started=true

func shuffle_once():
	slot=(slot+rng.randi_range(1,cars.size()-1))%cars.size() if slot>=0 else rng.randi_range(0,cars.size()-1)
	view=(view+rng.randi_range(1,VIEWS.size()-1))%VIEWS.size() if view>=0 else rng.randi_range(0,VIEWS.size()-1)
	changes+=1
	deck[0].image.texture=previews[slot]
	deck[0].caption.text=Car.TYPES[int(cars[slot].model)]
	deck[1].image.texture=shots[view]
	deck[1].caption.text=VIEWS[view]
	# Keep the five-second draw and slow gently as the cards settle.
	interval=0.47 if reduced else 0.092+0.155*pow(elapsed/DURATION,3.0)
	next=elapsed+interval
	if not locked: sound.fx("shuffle")

func _process(_dt):
	if not started: return
	elapsed=(Time.get_ticks_usec()-began)/1000000.0
	animate()

func animate():
	if elapsed<DURATION:
		if elapsed>=next: shuffle_once()
		ready_label.text=str(ceili(DURATION-elapsed))
	elif not locked:
		locked=true
		shuffle_once()
		sound.fx("stamp")
		sound.growl(int(cars[slot].model))
		status.text="Your drive is ready!"
		var phase="Dawn" if clock<5400 else ("Day" if clock<18000 else ("Dusk" if clock<23400 else "Night"))
		ready_label.text=Run.MAPS[route]+"     •     "+phase
	line.size.x=maxf(1,558*minf(elapsed/DURATION,1.0))
	var join=smoothstep(5.38,5.96,elapsed)
	var pulse=0.0 if locked or reduced else sin(clampf((next-elapsed)/interval,0,1)*PI)
	for i in 2:
		var card=deck[i].root
		var sign_x=2*i-1
		card.rotation=0 if reduced else sign_x*pulse*0.042
		card.scale=Vector2.ONE*(1.0-0.04*pulse)
		card.position=Vector2(426+sign_x*lerpf(267,212,join),194-8*pulse)
	if elapsed>=END:
		started=false
		chosen.emit(slot,view,route,clock)
