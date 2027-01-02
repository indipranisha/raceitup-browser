extends Node
const Car = preload("car.gd")
const Run = preload("run.gd")
const World = preload("world.gd")
const UI = preload("ui.gd")
const Collection = preload("collection.gd")
const Profile = preload("profile.gd")
const Sound = preload("sound.gd")
const Dash = preload("dashboard.gd")
const WEBSITE = "https://raceitup.prateekdubey.in"
const NAVY = UI.NAVY
const BLUE = UI.BLUE
const GREEN = UI.GREEN
const GOLD = UI.GOLD
const RED = UI.RED
const WHITE = UI.WHITE
const TEAL = UI.TEAL
var players=preload("players.gd").new()
var introduction=true
var arrival
var showroom_model=-1
var rotating=-1
var backgrounded=false
var keyboard_drive=false
var world = World.new()
var ui = UI.new()
var sound = Sound.new()
var jamendo = preload("jamendo_catalog.gd").new()
var profile
var updates=preload("update_menu.gd").new()
var data
var opts
var run
var field
var grid_intro
var race_menu=preload("race_menu.gd").new()
var page = ""
var mode = false
var tier = 0
var route = 0
var active_slot=0
var shuffle
var random_session=false
const CUP_ROUTES=[3,4,7]
var cup_round=-1
var cup_scores=[]
var cup_counted=false
var brake_lesson=false
var lesson_done=false
var goals_visible_until=0
var drive_view=0
var initial_clock=0
const Shuffle=preload("shuffle.gd")

var keys = {}
var shifts = {}
const MOUSE_POINTER = -1
var fingers = {}
const PAD_KEYS={"forward":[KEY_W,KEY_UP],"reverse":[KEY_S,KEY_DOWN],"left":[KEY_LEFT,KEY_A],"right":[KEY_RIGHT,KEY_D],"brake":[KEY_SPACE,KEY_NONE],"boost":[KEY_SHIFT,KEY_NONE]}
var pads = {}
var blocked_touch = {}

var back = Callable()
var dash
var hud = {}

var hint_time = 0
var garage
var web_lifecycle
var lifecycle_callback
var web_assets=preload("web_assets.gd").new()
var smoke = false
var record_index = 0
var focus_memory = {}
var prev_page = ""
var gamepad_focus = false
var tutorial = [false,false,false]


func _ready():
	if OS.has_feature("web"): Engine.max_fps=60
	get_tree().auto_accept_quit = false
	Input.use_accumulated_input=false
	smoke = "--verify" in OS.get_cmdline_user_args() and OS.has_feature("editor")
	if smoke:
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists("user://test-profile.json"+suffix): DirAccess.remove_absolute("user://test-profile.json"+suffix)
	introduction=not smoke and not profile
	if not profile: profile = Profile.new("user://test-profile.json" if smoke else "")
	data = profile.data
	opts = data.options
	add_child(world)
	world.ads.refresh(profile)
	world.configure(opts.graphics)
	add_child(ui)
	add_child(sound)
	add_child(jamendo)
	jamendo.changed.connect(refresh_jamendo)
	sound.setup(opts,data.queue)
	ui.on_press = func(): sound.fx("tap")
	garage = preload("garage.gd").new()
	add_child(garage)
	garage.setup(self)
	add_child(updates)
	updates.setup(self)
	tier = profile.open_level()
	suggest()
	home()
	if OS.has_feature("web"):
		var bridge=JavaScriptBridge.get_interface("raceitupLifecycle")
		if bridge:
			lifecycle_callback=JavaScriptBridge.create_callback(browser_event)
			web_lifecycle=bridge.watchPage(lifecycle_callback)
	web_assets.warm_fleet(self)
	# Only the native boot logo floats over the desktop. Restore the normal
	# game window as soon as the first scene is ready.
	if get_window().transparent: get_window().transparent=false
	if smoke: verify.call_deferred()

func suggest():
	for j in Run.COURSES:
		if not data.stamps.has(Run.stamp(tier,j)):
			route = j
			return
	route = 0

func screen(name,go_back=Callable()):
	if page=="jamendo" and name!="jamendo": jamendo.cancel()
	rotating=-1
	if is_instance_valid(arrival): arrival.finish()
	arrival=null
	var f = get_viewport().gui_get_focus_owner()
	if f and f is Button: focus_memory[page]=f.text
	page = name
	if name!="race": world.blur.visible=false
	clear_controls()
	ui.clear()
	back = go_back
	sound.paused = run!=null and name!="race"
	sound.drive(null)
	if gamepad_focus and name!="players": refocus.call_deferred(name)

func refocus(name):
	if name!=page or page=="race": return
	for n in ui.get_children():
		if n is Button and n.visible and n.text and n.text==focus_memory.get(name) and not n.disabled:
			n.grab_focus()
			return
	if ui.focus_first: ui.focus_first.grab_focus()

func speak(t):
	if not opts.voice or opts.mute or smoke or opts.speech==0: return
	var voices = DisplayServer.tts_get_voices_for_language("en")
	if voices: DisplayServer.tts_speak(t,voices[0],int(opts.speech),1.0,1.0,0,true)

func showroom_sound(model,arriving=false):
	if arriving or showroom_model!=model:
		showroom_model=model
		if arriving:
			sound.growl(model,preload("arrival.gd").TRAVEL_SECONDS)
		else:
			sound.growl(model)

func home_preview(design,arriving):
	if not world.car:
		if not await web_assets.car_progress(self,640): return
		world.display_car(design)
		world.showroom(false)
	if arriving and not opts.reduced:
		arrival=preload("arrival.gd").new()
		ui.add_child(arrival)
		ui.move_child(arrival,0)
		arrival.begin(world.car)
	showroom_sound(int(design.model),arriving)
	ui.panel(529,502,222,40,"#091b32ba",19)
	ui.text("Drag to turn",529,502,222,40,19,WHITE,1,false)

func home():
	cup_round=-1
	field=null
	if is_instance_valid(world.mirror): world.mirror.free()
	run = null
	random_session=false
	screen("home")
	world.spin = 2.29
	var design=data.cars[data.slot]
	world.garage(design if web_assets.car_ready(design.model) else null)
	if introduction and data.player.is_empty():
		players.choose(self)
		return
	home_preview(design,introduction)
	introduction=false
	ui.title()
	updates.button()
	if not OS.has_feature("web"): updates.service.refresh_if_due(true)
	var driver=data.player if data.player else "Player"
	var short_name=driver if driver.length()<=7 else driver.left(6)+"…"
	ui.button(short_name,901,33,161,69,players.choose.bind(self),NAVY,"player",17).tooltip_text="Change player • "+driver
	ui.button("",34,33,75,69,toggle_sound,NAVY,"mute" if opts.mute else "sound").tooltip_text = "Sound"
	ui.button("",1074,33,75,69,records,NAVY,"cup").tooltip_text = "Records and collection"
	ui.button("",1168,33,75,69,settings,NAVY,"gear").tooltip_text = "Settings"
	ui.button("My car",74,564,362,94,garage.open,NAVY,"car",25)
	ui.focus_first=ui.button("Drive",452,564,360,94,drive_menu,GREEN,"drive",39)
	ui.button("Random Free Roam",828,564,378,94,random_roam,NAVY,"shuffle",22)
	if data.stamps.size()==Run.LEVELS.size()*Run.COURSES.size(): ui.text("CHAMPION",440,151,400,42,27,GOLD)
	if profile.warning: ui.text(profile.warning,390,671,500,40,22,NAVY)

func world_tour():
	mode=true
	random_session=false
	route=5
	start()

func random_roam():
	if page not in ["home","drive"]: return
	if web_assets.pending(self,["fleet"],show_shuffle): return
	show_shuffle()

func show_shuffle():
	screen("shuffle",home)
	shuffle=Shuffle.new()
	ui.add_child(shuffle)
	shuffle.chosen.connect(begin_random,CONNECT_ONE_SHOT)
	shuffle.build(ui,data.cars,world.env,opts.reduced,sound,randi())
	var speed_label="Car speed   %d km/h"%opts.random_speed
	if opts.limit<opts.random_speed: speed_label+="    •    Limited to %d km/h"%opts.limit
	ui.text(speed_label,140,644,1000,44,22,"#a6c7e9")
	ui.button("",37,36,72,66,home,NAVY,"back")
	ui.focus_first=ui.button("Drive now",1010,536,217,63,reveal_random,GREEN,"",23)
	ui.button("Reroll",53,536,217,63,reroll_random,BLUE,"",22)

func reveal_random():
	if page!="shuffle": return
	shuffle.elapsed=shuffle.END
	shuffle.animate()

func reroll_random():
	if page!="shuffle": return
	page="drive"
	random_roam()

func begin_random(slot,view,place,clock_tick):
	if page!="shuffle": return
	mode=true
	route=place
	active_slot=slot
	drive_view=view
	initial_clock=clock_tick
	random_session=true
	start()

func toggle_sound():
	opts.mute = not opts.mute
	profile.save()
	home()

func drive_menu():
	cup_round=-1
	mode = false
	tier = profile.open_level()
	suggest()
	random_session=false
	race_menu.drive(self)

func maps():
	random_session=false
	screen("maps",drive_menu)
	ui.heading("Pick your drive",drive_menu)
	ui.button("Solo Race",65,114,350,70,choose_mode.bind(false),GREEN if not mode else NAVY,"flag",31)
	ui.button("Free Roam",459,114,360,70,choose_mode.bind(true),GREEN if mode else NAVY,"map",31)
	ui.button("World Tour",863,114,350,70,world_tour,TEAL,"globe",29)
	for i in 5:
		var x = 62+i*233
		var locked = not mode and i>profile.open_level()
		var t = "Level %d  •  %s"%[i+1,"Locked" if locked else "%d/%d"%[profile.count(i),Run.COURSES.size()]]
		if mode: t="Level %d\n%d km/h"%[i+1,Run.CAPS[i]]
		var n = ui.button(t,x,223,220,63,pick_level.bind(i),BLUE if tier!=i else GOLD,"",18 if mode else 21)
		n.disabled = locked
	for j in Run.COURSES.size():
		var i=Run.COURSES[j]
		var x=43+j*172
		var y=319
		var card=ui.button(Run.MAPS[i],x,y,162,183,pick_map.bind(i),BLUE if route==i else NAVY,"",17)
		for state in ["normal","hover","pressed","hover_pressed","focus"]:
			var style=card.get_theme_stylebox(state)
			style.set_corner_radius_all(5)
			style.content_margin_top=63
			if state!="focus":
				style.border_color=Color(UI.FLARE if route==i else ("#b9c3d2" if state=="hover" else UI.RIM))
				style.set_border_width_all(3 if route==i else 1)
		var picture=TextureRect.new()
		picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		picture.texture=load("res://assets/route%d.jpg"%i)
		picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
		ui.place(picture,x+7,y+7,148,84)
		map_badge(card,i,x,y)
		var cleared=data.stamps.has(Run.stamp(tier,i))
		var bits=profile.medal_bits(tier,i)
		var total=int(bool(bits&1))+int(bool(bits&2))+int(bool(bits&4))
		var status=("%d/3 medals"%total if total else "Cleared!") if cleared else ("Selected" if route==i else "")
		ui.text(status,x,y+143,162,24,15,GOLD if cleared else WHITE)
	var details=Run.LEVELS[tier]+"    /    "+("Endless drive" if mode else km(opts.length_m))+"    /    "+Run.MAPS[route]
	if tier>=2:
		var protected_drive=opts.slow or opts.assist
		details+="    •    "+("Auto slow on" if protected_drive else "Manual braking")
		ui.button("Auto slow   "+("ON" if protected_drive else "OFF"),75,590,284,63,toggle_slow,GREEN if protected_drive else BLUE,"",20).disabled=opts.assist
	ui.text(details,64,505,1152,33,21)
	var tip="Collect five in 60 seconds" if mode and opts.goals else "Explore at your own pace"
	if not mode: tip=medal_target(tier,route)
	if tier==2 and not opts.slow and not opts.assist: tip+="   •   Space / Stop to brake"
	ui.text(tip,40,539,1200,32,18,"#a9f6ff")
	if data.stamps.size()==35 and not mode: ui.button("Champion",970,31,228,60,champion,TEAL,"",20)
	ui.focus_first = ui.button("Play",438,578,404,94,start,GREEN,"flag",43)
	ui.button("Settings",941,592,225,65,settings,NAVY,"gear",21)

func map_badge(card,i,x,y):
	# Route photos ship at boot. Only the collectible badges need the tracks pack.
	if not await web_assets.wait_in_menu("tracks",card): return
	ui.panel(x+105,y+43,50,50,"#0b111de8",8)
	Collection.image(ui,i,x+107,y+45,46)

func toggle_slow():
	opts.slow=not opts.slow
	profile.save()
	maps()

func medal_target(level,course):
	var bits=profile.medal_bits(level,course)
	if not (bits&1): return "Clean pass   •   Change lane and overtake without a bump"
	if not (bits&2): return "Collector   •   Find %d items"%Run.item_target(opts.length_m)
	if not (bits&4): return "Pace   •   Change lane and beat "+precise_clock(Run.target_ticks(level,opts.length_m))
	return "All three medals earned   •   Race your best time"

func choose_mode(v):
	mode = v
	if route==5: route=0
	if not mode: tier = mini(tier,profile.open_level())
	maps()

func pick_level(i):
	tier = i
	if not mode: suggest()
	maps()
func pick_map(i):
	route = i
	speak(Run.MAPS[i])
	maps()

func restart_computer():
	start_computer(true)

func start_computer(quick=false):
	cup_counted=false
	if web_assets.pending(self,["fleet","tracks"],start_computer.bind(quick)): return
	field=race_menu.field(self)
	active_slot=race_menu.slot
	drive_view=int(opts.view)
	mode=false
	random_session=false
	run=field.cars[0]
	launch(quick)

func start():
	if web_assets.pending(self,["fleet","tracks"],start): return
	field=null
	if not random_session:
		active_slot=data.slot
		drive_view=int(opts.view)
		initial_clock=data.clock
	var drive_tier=Run.CAPS.find(int(opts.random_speed)) if random_session else tier
	run=Run.new(opts,drive_tier,route,mode,initial_clock,randi(),int(data.cars[active_slot].model))
	launch()

func launch(quick=false):
	run.random_drive=random_session
	run.opts.view=drive_view
	if random_session: run.start=0
	tutorial = [false,false,false]
	brake_lesson=not field and not run.tour and run.level==2 and not run.opts.slow and not run.opts.assist and not run.cruising
	lesson_done=false
	goals_visible_until=0
	if is_instance_valid(world.mirror): world.mirror.free()
	var vp = SubViewport.new()
	vp.size = Vector2i(490,132)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	if OS.has_feature("web"):
		# Keep input and physics out of the race until all scenery is ready.
		screen("loading")
		ui.panel(0,0,1280,720,"#081b30",0)
		ui.text(Run.MAPS[route],100,255,1080,85,52)
		ui.text("Preparing your drive…",100,346,1080,52,26,"#b8e9ff")
		ui.panel(360,426,560,14,NAVY,7)
		var bar=ui.panel(360,426,1,14,"#41e4bb",7)
		await RenderingServer.frame_post_draw
		if page!="loading": return
		await world.driving(data.cars[active_slot],run,vp,func(progress): bar.size.x=560*progress)
	else:
		world.driving(data.cars[active_slot],run,vp)
	if page=="closing": return
	if backgrounded:
		make_hud()
		pause()
		return
	if field and not quick:
		screen("grid_intro",end_intro)
		sound.paused=false
		grid_intro=preload("grid_intro.gd").new()
		grid_intro.begin(self)
		return
	begin_countdown()

func end_intro():
	if page!="grid_intro" or not grid_intro: return
	grid_intro.finish(self)
	grid_intro=null
	begin_countdown()

func begin_countdown():
	make_hud()
	if run.start: sound.growl(run.model)
	sound.fx("go" if random_session else "tick")
	speak("Go" if random_session else "Ready")

func make_hud():
	screen("race",pause)
	dash = Dash.new()
	dash.road=run
	dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dash)
	dash.driver = data.cars[active_slot].name
	hud = {}
	hud.frame = ui.panel(458,16,364,108,NAVY,16,3)
	var mirror = TextureRect.new()
	mirror.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mirror.flip_h = true
	ui.place(mirror,465,23,350,94)
	hud.mirror = mirror
	mirror.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mirror.texture = world.mirror.get_texture()
	ui.panel(24,25,322,78,"#102c50da",19)
	hud.region=ui.text(Run.MAPS[route],44,30,283,32,21,WHITE,0)
	hud.time=ui.text("",44,60,284,32,18,"#a9f6ff",0)
	hud.line=ui.panel(42,93,280,5,"#41e4bb",3)
	ui.button("",836,25,76,70,change_driver,NAVY,"player").tooltip_text="Change player • "+data.player
	ui.button("",1176,25,76,70,pause,NAVY,"pause")
	ui.button("",1091,25,76,70,change_view,NAVY,"camera")
	ui.button("",1006,25,76,70,honk,NAVY,"horn")
	hud.light = ui.button("",921,25,76,70,lights,NAVY,"lamp")
	ui.panel(24,160,322,51,"#09152cf7",8)
	hud.score=ui.text("",41,162,172,45,24,"#ffe34b",0)
	Collection.image(ui,run.route,168,163,42)
	hud.items=ui.text("",210,162,123,45,17,WHITE,2)
	if field:
		ui.panel(24,217,322,53,"#09152cf7",8)
		hud.place=ui.text("",41,218,109,49,27,"#ffe34b",0)
		hud.gap=ui.text("",126,218,209,49,15,WHITE,2)
	if run.tour and not field:
		hud.stars=ui.text("",192,59,106,32,18,GOLD,2)
		hud.star=Collection.image(ui,Collection.Art.STAR,300,60,30)
	if not run.roam:
		hud.timer=ui.text("",241,29,84,31,17,"#a9c8de",2)
		hud.region.size.x=196
		hud.region.add_theme_font_size_override("font_size",17)
		hud.time.add_theme_font_size_override("font_size",23)
		hud.time.add_theme_color_override("font_color",WHITE)
	hud.info = ui.text("",870,105,380,44,21,WHITE,2)
	hud.info.add_theme_constant_override("outline_size",8)
	hud.info.add_theme_color_override("font_outline_color",Color(NAVY))
	hud.speed=ui.text("",584,630,112,54,39)
	if ui.touch_controls:
		touch_button("left",24,554,128,120,"left","")
		touch_button("right",170,554,128,120,"right","")
		touch_button("brake",826,554,120,120,"brake","Stop",RED)
		touch_button("reverse",962,554,120,120,"reverse","Back")
		touch_button("forward",1098,540,158,134,"accelerate","Go",GREEN)
		touch_button("boost",1120,408,114,114,"boost","")
	else:
		touch_button("left",29,584,92,90,"left","")
		touch_button("right",140,584,92,90,"right","")
		touch_button("brake",854,572,108,102,"brake","Stop",RED)
		touch_button("reverse",974,572,108,102,"reverse","Back")
		touch_button("forward",1094,558,142,116,"accelerate","Go",GREEN)
		touch_button("boost",1115,466,100,78,"boost","")
	hud.notice = ui.panel(434,218,412,118,"#0d244bed",30,4)
	hud.message = ui.text("",435,220,410,112,45)
	hud.skip = ui.button("Hide" if field else "Rejoin",545,357,190,62,skip_repair,BLUE)
	hud.nitro=ui.text("",465,544,350,36,18,"#ffda86")
	hud.nitro.add_theme_constant_override("outline_size",6)
	hud.nitro.add_theme_color_override("font_outline_color",Color(NAVY))
	hud.proximity=ui.text("",357,198,566,32,17,"#ffda86")
	hud.proximity.add_theme_constant_override("outline_size",6)
	hud.proximity.add_theme_color_override("font_outline_color",Color(NAVY))
	for pad in pads.values(): pad.visible=not opts.compact
	hud.hint_back = ui.panel(347,142,586,49,"#11294bea",17)
	hud.hint = ui.text("",349,142,582,49,19,WHITE)
	update_hud(0)
func touch_button(action,x,y,w,h,symbol,label,col=NAVY):
	var n = ui.button(label,x,y,w,h,Callable(),col,symbol,26 if action=="forward" else 18)
	pads[action]=n
	n.focus_mode = Control.FOCUS_NONE
	# _input tracks the current pad, even when a finger slides to another button.
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.toggle_mode = true

func change_view():
	drive_view=(drive_view+1)%Run.VIEWS.size()
	run.opts.view=drive_view
	if not random_session: opts.view=drive_view
	speak(Run.VIEWS[drive_view])
	hint_time = 100
	profile.save()

func toggle_mirror():
	opts.mirror=not opts.mirror
	run.opts.mirror=opts.mirror
	sound.fx("tap")
	profile.save()
	if page=="pause": pause()

func honk():
	sound.horn(int(data.cars[active_slot].horn))

func lights():
	run.lamps = not run.lamps
	sound.fx("tap")

func skip_repair():
	if not run or run.recovery>180 or run.recovery<=120: return
	if field:
		run.hidden=true
	else:
		# Execute the standard restoration tick (health, chassis, traffic)
		# and release tick (shield, cruise) on the normal physics clock.
		run.recovery=121
		run.hidden=true

func clear_controls():
	keys.clear()
	shifts.clear()
	pads.clear()
	fingers.clear()
	blocked_touch.clear()

func pad_down(action):
	return fingers.find_key(action)!=null

func down(action,a,b=KEY_NONE):
	return pad_down(action) or keys.has(a) or keys.has(b)

func drive_pointer(id,pos,released):
	var tracked=fingers.has(id) or blocked_touch.has(id)
	if released:
		fingers.erase(id)
		blocked_touch.erase(id)
	elif not blocked_touch.has(id):
		# Keep tracking across the gap between Go and the bolt.
		if tracked: fingers[id]=""
		for action in pads:
			if pads[action].visible and pads[action].get_global_rect().has_point(pos):
				fingers[id]=action
				tracked=true
				break
	if tracked: get_viewport().set_input_as_handled()

func _input(e):
	if page=="closing": return
	if page=="home" and world.car:
		if (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch:
			var id=e.index if e is InputEventScreenTouch else 10000
			if not e.pressed and rotating==id: rotating=-1
			elif e.pressed and e.position.y>150 and e.position.y<545:
				rotating=id
				if is_instance_valid(arrival): arrival.finish(); arrival=null
		elif (e is InputEventMouseMotion and rotating==10000) or (e is InputEventScreenDrag and rotating==e.index):
			world.spin+=e.relative.x*.012
			world.car.rotation.y=world.spin
			return
	if page=="race" and (e is InputEventMouseMotion or e is InputEventMouseButton or e is InputEventScreenTouch):
		keyboard_drive=false
	if page=="garage" and garage.interact(e): return
	if page=="race" and (e is InputEventScreenTouch or e is InputEventScreenDrag):
		if e is InputEventScreenDrag and not fingers.has(e.index): return
		drive_pointer(e.index,e.position,e is InputEventScreenTouch and (e.canceled or not e.pressed))
		return
	# A touch can also generate a mouse click. A second pointer would keep
	# the original accelerator pressed when the finger moves away.
	if page=="race" and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			drive_pointer(MOUSE_POINTER,e.position,e.canceled or not e.pressed)
		elif e is InputEventMouseMotion and fingers.has(MOUSE_POINTER):
			drive_pointer(MOUSE_POINTER,e.position,not (e.button_mask & MOUSE_BUTTON_MASK_LEFT))
	if not e is InputEventKey: return
	# Some keyboards report only a physical code. Never store KEY_NONE,
	# which is also the placeholder for a missing secondary binding.
	var code=e.keycode if e.keycode!=KEY_NONE else e.physical_keycode
	if e.physical_keycode==KEY_SHIFT: code=KEY_SHIFT
	if code==KEY_NONE: return
	if not e.pressed:
		if code==KEY_SHIFT:
			if e.location==KEY_LOCATION_UNSPECIFIED:
				shifts.clear()
			else:
				shifts.erase(e.location)
				shifts.erase(KEY_LOCATION_UNSPECIFIED)
			if shifts: return
		keys.erase(code)
		if code in [KEY_W,KEY_UP] and shifts.is_empty() and not keys.has(KEY_W) and not keys.has(KEY_UP):
			keys.erase(KEY_SHIFT)
		return
	if e.echo: return
	if page=="grid_intro" and code in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		end_intro()
		return
	if code==KEY_ESCAPE and back.is_valid():
		get_viewport().set_input_as_handled()
		back.call()
		return
	if page=="pause" and code==KEY_M:
		toggle_mirror()
		return
	if page!="race":
		if not get_viewport().gui_get_focus_owner() and ui.focus_first and code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_ENTER]:
			gamepad_focus = true
			ui.focus_first.grab_focus()
			if code==KEY_ENTER: ui.focus_first.pressed.emit()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if code in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		keyboard_drive=true
	if code==KEY_SHIFT:
		shifts[e.location]=true
	elif code in [KEY_W,KEY_UP] and e.shift_pressed:
		# A Shift held before starting or resuming has no race key-down.
		# Infer it only on a fresh throttle press, never on auto-repeat.
		keys[KEY_SHIFT]=true
	keys[code] = true
	match code:
		KEY_L: lights()
		KEY_H: honk()
		KEY_V: change_view()
		KEY_M: toggle_mirror()
		KEY_ENTER: skip_repair()

func _exit_tree():
	if web_lifecycle: web_lifecycle.remove()
	web_lifecycle=null
	lifecycle_callback=null

func browser_event(args):
	if page=="closing": return
	match args[0]:
		"hidden": _notification(NOTIFICATION_APPLICATION_PAUSED)
		"visible": _notification(NOTIFICATION_APPLICATION_RESUMED)
		"rotate":
			# CSS can move a held control without a matching touchend.
			rotating=-1
			if page=="race" and (not fingers.is_empty() or not blocked_touch.is_empty()):
				pause()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		backgrounded=false
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and not smoke and not backgrounded:
		backgrounded=true
		rotating=-1
		if page=="grid_intro": end_intro()
		if profile: profile.save(true)
		if page=="race": pause()
		elif page=="shuffle": home()
	if what==NOTIFICATION_WM_CLOSE_REQUEST and profile and page!="closing":
		shutdown()

# A failed write pauses the transition. The same record is kept for retry,
# including its original time, stamp and personal-best calculation.
func save_failed(next,quitting=false):
	screen("save_failed")
	ui.panel(0,0,1280,720,"#071728cc",0)
	ui.panel(198,154,884,412,NAVY,24)
	ui.text("Progress not saved",218,180,844,76,40)
	var reason=ui.text(profile.warning,218,266,844,50,23,GOLD)
	ui.text("Quitting now will lose unsaved changes." if quitting else "Your changes are still here until you quit.",218,320,844,53,23)
	ui.focus_first=ui.button("Try again",251,402,345,78,func():
		if profile.save(): next.call()
		else: reason.text=profile.warning+" • Still not saved"
	,GREEN)
	ui.button("Quit without saving" if quitting else "Continue unsaved",625,402,401,78,next,RED if quitting else BLUE)

func shutdown():
	if page=="closing": return
	if profile:
		var saved=profile.record(run).saved if run else profile.save()
		if not saved:
			save_failed(finish_shutdown,true)
			return
	await finish_shutdown()

func finish_shutdown():
	if page=="closing": return
	page="closing"
	sound.shutdown()
	await sound.drain()
	get_tree().quit()

func change_driver():
	if field: confirm(players.choose.bind(self))
	else: players.choose(self)

func _physics_process(_dt):
	if page=="computer_results":
		if not field.cars[field.order.back()].finished:
			field.step(false,false,0,false,false)
			race_menu.refresh(field)
			if cup_round>=0: race_menu.update_cup(field)
		return
	if page!="race": return
	var turn = int(down("right",KEY_D,KEY_RIGHT))-int(down("left",KEY_A,KEY_LEFT))
	# The on-screen bolt is a second accelerator. Keyboard Shift stays a modifier.
	var bolt = pad_down("boost")
	var forward = bolt or down("forward",KEY_W,KEY_UP)
	var controller=field if field else run
	controller.step(forward,down("reverse",KEY_S,KEY_DOWN),turn,down("brake",KEY_SPACE),bolt or keys.has(KEY_SHIFT))
	if brake_lesson and run.braking and run.speed>15 and down("brake",KEY_SPACE): lesson_done=true
	if run.speed>0: tutorial[0]=true
	if run.direction: tutorial[1]=true
	if run.speed<0: tutorial[2]=true
	for event in run.events:
		if event=="hit":
			# Preserve throttle only. Boost and steering require a new press.
			shifts.clear()
			for key in keys.keys():
				if not key in [KEY_W,KEY_UP]: keys.erase(key)
			for id in fingers.keys():
				if fingers[id]!="forward":
					blocked_touch[id]=true
					fingers.erase(id)
		if event=="go":
			if field: profile.begin_competition(run)
			speak("Go")
		if event=="pass" and not field: hint_time = -80
		sound.fx(event,run.gear,run)
	run.events.clear()
	if hint_time: hint_time += -1 if hint_time>0 else 1
	if not field and run.hidden and run.recovery==120: run.recovery=1
	if run.finished: results()

func _process(dt):
	if page=="grid_intro": grid_intro.advance(self,dt)
	elif page=="race": update_hud(dt)
	elif page=="garage": garage.animate(dt)

func km(metres):
	return "%.2f km"%(metres/1000.0)

func clock(ticks):
	return "%d:%02d"%[int(ticks/3600.0),int(ticks/60.0)%60]

func update_hud(dt):
	var r = run
	world.draw_race(r,drive_view,dt)
	sound.drive(r)
	dash.view = drive_view
	dash.gear=r.gear_label()
	dash.return_arrow = not field and not r.recovery and not r.tour and r.x>0.25
	for key in pads:
		pads[key].set_pressed_no_signal(down(key,PAD_KEYS[key][0],PAD_KEYS[key][1]))
	dash.health=r.health
	dash.recent_loss=r.damage_amount if r.health>0 and not r.opts.reduced and r.elapsed-r.damage_tick<60 else 0
	dash.speed=r.speed
	dash.charge=r.fuel/6000.0
	dash.power=r.boost_power
	dash.queue_redraw()
	if mode:
		hud.time.text=km(r.path)
	else:
		# Truncate rather than announcing 2.00 km five metres early.
		hud.time.text="%.2f / %s"%[floorf(r.progress_m()/10.0)/100.0,km(r.finish_m)]
		hud.timer.text=clock(r.elapsed)
	hud.score.text=str(r.score())+" pts"
	var bonus=r.elapsed-r.pickups.last_tick<65
	hud.items.text="+%d pts"%Run.Pickups.VALUE if bonus else "%s  ×%d"%[Run.Pickups.NAMES[r.route],r.pickups.count]
	hud.items.add_theme_color_override("font_color",Color("#58ffcc" if bonus else "#ffffff"))
	if field:
		hud.place.text="%d / %d"%[field.rank,field.SIZE]
		var next=field.cars[field.order[1 if field.rank==1 else field.rank-2]]
		var gap=absf(next.nose()-r.nose())
		hud.gap.text="%s  %.1f m %s"%[field.NAMES[next.entrant],gap,"back" if field.rank==1 else "ahead"]
		hud.gap.tooltip_text="Behind you" if field.rank==1 else "Ahead of you"
		hud.time.text="%.2f km left"%(ceilf(maxf(0.,r.finish_m-r.progress_m())/10.)/100.)
		if r.tour:
			dash.tour=r.tour
			hud.region.text="Tour   •   %d / 10"%r.gates
	elif r.tour:
		var t=r.tour
		hud.region.text=t.NAMES[t.region]
		hud.stars.text="%d / %d"%[t.found.size(),t.stars.size()]
		if t.gate_time: hud.region.text+="   "+clock(t.gate_time)
		dash.tour=t
	hud.line.visible = not mode
	hud.line.size.x = 280*clampf(r.progress_m()/r.finish_m,0,1)
	hud.speed.visible=drive_view!=1
	hud.speed.text=str(roundi(absf(r.speed)))
	if hud.get("lamps_on")!=r.lamps:
		hud.lamps_on=r.lamps
		for state in ["normal","hover","focus"]:
			hud.light.add_theme_color_override("icon_"+state+"_color",Color(UI.FLARE if r.lamps else UI.PAPER))
	hud.info.text = Run.VIEWS[drive_view] if hint_time>0 else ("Near miss!" if hint_time<0 else "")
	if r.tour and r.tour.notice: hud.info.text=r.tour.message
	if field and field.ticks<field.cue_until: hud.info.text=field.cue
	hud.info.visible=not r.shield
	var msg = ""
	if r.start: msg = str(ceili(r.start/60.0))
	elif r.recovery>120 and not r.hidden: msg = "Repairing..."
	elif r.recovery and r.recovery<=120: msg = str(ceili(r.recovery/60.0))
	elif r.elapsed<40 or r.shield>265: msg = "Go!"
	hud.message.text = msg
	hud.notice.visible = msg!=""
	hud.message.visible = msg!=""
	hud.skip.visible = r.recovery<=180 and r.recovery>120 and not r.hidden
	if ui.touch_controls and not keyboard_drive:
		hud.hint.text = "Hold Go to drive or the bolt for Nitrox." if not tutorial[0] else "Hold an arrow to steer. Hold the bolt for Nitrox."
	else:
		hud.hint.text = "W / Up  Go    A D / Arrows  Steer    S / Down  Back" if not tutorial[0] else ("A D / Left Right   Steer     •     Shift + W   Boost" if not tutorial[1] else "Shift + W   Boost     •     H   Horn     •     V   View")
	hud.hint.visible = opts.hints and not r.recovery and not r.start and r.elapsed<240 and not tutorial[1]
	driving_cues(r)
	hud.hint_back.visible = hud.hint.visible
	hud.frame.visible=r.opts.mirror
	hud.mirror.visible=r.opts.mirror
	var width = 466 if r.speed<0 else 350
	hud.mirror.size = Vector2(width,width*0.269)
	hud.mirror.position.x = 640-width*0.5
	hud.frame.position = hud.mirror.position-Vector2(7,7)
	hud.frame.size = hud.mirror.size+Vector2(14,14)

func driving_cues(r):
	hud.nitro.text=""
	hud.proximity.text=""
	if r.start or r.recovery: return
	if r.locked:
		hud.nitro.text="Release Shift / boost" if r.fuel else "Empty  •  Release boost"
	elif r.auto_braking: hud.nitro.text="Auto slow  •  Traffic ahead"
	elif r.speed>=r.opts.limit: hud.nitro.text="Speed limit"
	elif r.fuel==6000 and r.stats.nitro>0: hud.nitro.text="Nitrox ready"
	var cue=""
	if field:
		var sides=[false,false]
		for other in field.cars.slice(1):
			if other.finished or other.recovery: continue
			if absf(field.delta(r,other))<9. and absf(other.x-r.x)<5.:
				sides[int(other.x>r.x)]=true
		hud.proximity.text=("◀  Car left    " if sides[0] else "")+("    Car right  ▶" if sides[1] else "")
		if r.finish_m-r.nose()>80.:
			var lane=r.line_lane()
			var dx=Run.LANES[lane]-r.x
			var arrow="Hold" if absf(dx)<1.4 else ("Left" if dx<0 else "Right")
			if absf(dx)>=1.4 and sides[int(dx>0)]: arrow="Wait for space"
			cue="Lane %d  •  %s   /   Items %d of %d"%[lane+1,arrow,r.pickups.count,Run.item_target(r.finish_m)]
	elif r.tour:
		cue=r.tour.guidance(r.opts.junctions)
	elif brake_lesson and r.elapsed<360:
		cue="Good braking!  •  Accelerate when clear" if lesson_done else "Try braking  •  Space / Stop before traffic"
	else:
		cue=r.pass_hint()
	if r.roam and not r.tour and r.opts.goals and not r.goal_hidden:
		if r.goal_ended:
			if not goals_visible_until: goals_visible_until=r.elapsed+300
			if r.elapsed<goals_visible_until: hud.info.text="Goal complete!" if r.goal_won else "Try again in Pause"
		elif r.goal_start>=0: hud.info.text="Collect 5   •   %d/5   •   %ds"%[r.pickups.count-r.goal_items,ceili((3600+r.goal_start-r.elapsed)/60.)]
	if not field and r.clean_pass and not r.roam and not r.tour and hint_time==0:
		hud.info.text="Clean pass earned"
	if cue and (r.elapsed>100 or tutorial[0]):
		hud.hint.text=cue
		hud.hint.visible=opts.hints

func pause():
	world.mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	screen("pause",resume)
	ui.heading("Pit stop",resume)
	ui.text("%d pts"%run.score(),342,31,184,54,23,"#ffe34b",0)
	var standing="Position %d / %d"%[field.rank,field.SIZE] if field else "%d near misses"%run.stats.passes
	ui.text("%s   •   %s   •   Top %d km/h"%[km(run.progress_m()),standing,roundi(run.stats.peak)],531,31,692,54,21,"#a9f6ff",2)
	ui.focus_first = ui.button("Resume",417,141,446,95,resume,GREEN,"resume",40)
	ui.button("Restart",245,279,378,76,confirm.bind(restart_computer if field else start),BLUE,"restart",29)
	ui.button("Settings",656,279,378,76,settings,NAVY,"gear",29)
	ui.button("Garage",245,389,378,76,confirm.bind(garage.open),TEAL,"car",29)
	ui.button("Home",656,389,378,76,confirm.bind(home),NAVY,"home",29)
	ui.button(("Mirror   " if ui.touch_controls else "M   Mirror   ")+("ON" if opts.mirror else "OFF"),245 if mode else 451,497,378,74,toggle_mirror,TEAL,"",24)
	if mode: ui.button("Change route",656,497,378,74,confirm.bind(maps),BLUE,"map",26)
	if run.roam and not run.tour and opts.goals:
		ui.button("New goal",340,576,288,39,begin_goal,TEAL,"",17)
		ui.button("Hide goal",652,576,288,39,hide_goal,BLUE,"",17)
	if run.tour and not field: ui.text("%d / 10 places    •    %d / 30 stars    •    %d circuits    •    %d / 4 scenic passes"%[run.tour.seen.size(),run.tour.found.size(),run.tour.gates,run.tour.passes.size()],124,574,1032,44,20)
	if ui.touch_controls:
		ui.text("Hold Go to drive or the yellow bolt for Nitrox. Tap the camera to change view.",35,611,1210,56,22)
	else:
		ui.text("L   Lights     •     H   Horn     •     V   Camera     •     Space   Brake     •     Shift + W   Nitrox",35,611,1210,56,22)

func begin_goal():
	goals_visible_until=0
	run.start_goal()
	resume()

func hide_goal():
	run.goal_hidden=true
	resume()

func resume():
	make_hud()

func confirm(action):
	screen("confirm",pause)
	ui.heading("Leave this drive?",pause)
	ui.text("Leaving after Go counts as a withdrawal." if field else "Your Free Roam records will be saved." if mode else "This unfinished race won't earn a stamp.",120,218,1040,70,30)
	ui.button("Keep driving",239,350,380,88,resume,GREEN)
	ui.button("Leave",661,350,380,88,leave.bind(action),RED)

func leave(action):
	# Results and the podium already committed their run. Ignore stale
	# leave callbacks rather than submitting an empty race a second time.
	if not run: return
	if not profile.record(run).saved:
		save_failed(finish_leave.bind(action))
		return
	finish_leave(action)

func finish_leave(action):
	field=null
	select_recent()
	run = null
	world.mirror.free()
	if action!=start and action!=start_computer and action!=restart_computer:
		cup_round=-1
		if route==5: route=0
		random_session=false
		if action!=home: world.garage(data.cars[data.slot])
	action.call()

func results():
	if field:
		if profile.record(run).saved: race_menu.results(self)
		else: save_failed(race_menu.results.bind(self))
		return
	var earned=not data.stamps.has(Run.stamp(tier,route))
	var outcome=profile.record(run)
	if not outcome.saved:
		save_failed(show_results.bind(outcome.wins,earned))
		return
	show_results(outcome.wins,earned)

func show_results(wins,earned):
	select_recent()
	var result = run.result()
	var earned_bits=run.medals()
	var remaining=Run.item_target(run.finish_m)-result.pickups
	var pace_delta=result.time-Run.target_ticks(tier,run.finish_m)
	var pace_tip="Change lanes" if not run.moved_lane else ""
	if pace_delta>0:
		if pace_tip: pace_tip+=" + "
		pace_tip+="cut %.2f s"%(pace_delta/60.)
	run = null
	world.mirror.free()
	screen("results",home)
	speak("New personal best!" if wins else "Great drive!")
	var completed = earned and profile.count(tier)==Run.COURSES.size()
	sound.fx("level" if completed else "stamp")
	var title="Champion!" if completed and tier==4 else ("Level cleared!" if completed else "Map cleared!")
	ui.heading("Drive complete • Unsaved" if profile.warning else title,home)
	var reward=Collection.Art.CUP if wins else route
	var panel=Collection.face(ui,reward,128,129,311,377,true)
	if not opts.reduced: Collection.shine(panel)
	Collection.image(ui,reward,147,152,273)
	ui.text("Personal best" if wins else Collection.title(route),137,436,293,51,28,"#ffda86")
	ui.panel(465,129,685,377,"#0b111df4",9)
	ui.text(Run.MAPS[route],501,155,614,65,43,WHITE,0)
	ui.text("Level %d     •     %d of %d stamps"%[tier+1,profile.count(tier),Run.COURSES.size()],503,220,610,40,22,"#b1bfd4",0)
	ui.text("%s    •    %s    •    %d km/h"%[km(result.metres),precise_clock(result.time),result.peak],502,281,620,48,26,WHITE,0)
	ui.text("%d pts"%result.score,502,338,259,52,29,"#ffda86",0)
	Collection.image(ui,route,784,337,53)
	ui.text("%d collected"%result.pickups,845,338,270,52,24,WHITE,0)
	var medals=["Clean pass" if earned_bits&1 else "Pass cleanly"]
	medals.append("Collector" if earned_bits&2 else "%d more items"%remaining)
	medals.append("Pace" if earned_bits&4 else pace_tip)
	ui.text("  •  ".join(medals),502,390,620,34,17,GOLD,0)
	ui.text(best_summary(),502,431,370,51,18,"#56f2c2",0)
	ui.button("Best details" if wins else "Records",887,428,225,58,best_details if wins else records,NAVY,"cup",21)
	if tier==1 and profile.count(1)==Run.COURSES.size():
		ui.text("Cruiser   •   Space / Stop to brake",96,649,670,49,19,WHITE)
		var slow_button=ui.button("",770,650,388,50,Callable(),TEAL,"",18)
		slow_button.text="Auto slow   "+("ON" if opts.slow or opts.assist else "OFF")
		slow_button.disabled=opts.assist
		slow_button.pressed.connect(func():
			opts.slow=not opts.slow
			slow_button.text="Auto slow   "+("ON" if opts.slow else "OFF")
			profile.save())
	var finale=data.stamps.size()==35
	ui.focus_first = ui.button("Podium" if finale else "Next map",475,551,330,90,champion if finale else advance,GREEN,"next",30)
	ui.button("Again",147,560,273,75,start,BLUE)
	ui.button("Home",861,560,273,75,home,NAVY)

func best_summary():
	if profile.improvements.is_empty(): return "Finish recorded"
	if profile.improvements[0].change==null: return "First result saved"
	return "%d new bests  •  See details"%profile.improvements.size() if profile.improvements.size()>1 else best_line(profile.improvements[0])

func best_line(item):
	var metric=item.metric
	var labels={"peak":"Top speed","split":"500 m","passes":"Near misses","hits":"Fewest bumps","clean":"Clean distance","nitro":"Boost time","score":"Score","pickups":"Collected","time":"Finish time","metres":"Distance","average":"Avg speed"}
	var name=labels.get(metric,metric)
	if item.change==null: return name+"   •   First result"
	if metric=="time" and item.change==0: return "Finish tie   •   Fewer bumps"
	var unit=" s" if metric in ["time","split","nitro"] else " km/h" if metric in ["peak","average"] else " m" if metric in ["clean","metres"] else ""
	var amount=item.change/60. if unit==" s" else item.change
	return name+"   "+("%+.2f"%amount if unit else "%+d"%amount)+unit

func best_details():
	screen("improvements",records)
	ui.heading("New personal bests",records)
	for i in profile.improvements.size():
		var x=88+565*(i%2)
		var y=123+floori(i/2.)*77
		ui.panel(x,y,540,65,NAVY,8)
		ui.text(best_line(profile.improvements[i]),x+14,y,510,65,21,WHITE,0)
	ui.button("Again",147,600,273,75,start,BLUE)
	ui.button("Records",861,600,273,75,records,NAVY)
	var finale=data.stamps.size()==35
	ui.focus_first=ui.button("Podium" if finale else "Next map",475,600,330,75,champion if finale else advance,GREEN)

func champion():
	screen("champion",home)
	ui.heading("Campaign complete",home)
	ui.panel(112,124,1056,385,NAVY)
	Collection.image(ui,Collection.Art.CUP,172,161,280)
	ui.text("Champion",475,153,635,80,50,GOLD)
	ui.text("35 stamps   •   %d / 105 medals"%profile.medal_total(),465,235,655,55,27)
	ui.text("Champion Cup    /    3 races    /    High",459,322,665,48,22,"#a9f6ff")
	ui.text("Rainbow Town   •   Snowcap Pass   •   Car World",450,375,680,50,19)
	ui.text("Points by place   5 / 3 / 2 / 1    •    One session",447,425,688,42,17,"#a9f6ff")
	ui.button("Medal hunt",119,554,303,83,hunt_medal,BLUE)
	ui.focus_first=ui.button("Start cup",450,554,380,83,start_cup,GREEN,"cup",26)
	ui.button("Replay",858,554,303,83,maps,BLUE)

func hunt_medal():
	for level in 5:
		for course in Run.COURSES:
			if profile.medal_bits(level,course)!=7:
				tier=level
				route=course
				maps()
				return
	maps()

func start_cup():
	cup_scores=[0,0,0,0]
	cup_round=0
	race_menu.slot=data.slot
	race_menu.length_m=2000
	race_menu.skill=2
	race_menu.day=1
	tier=4
	cup_start_round()

func cup_start_round():
	route=CUP_ROUTES[cup_round]
	race_menu.seed_value=randi()
	start_computer(cup_round>0)

func cup_standings():
	if not field.cars[field.order.back()].finished: return
	if not cup_counted:
		for id in 4: cup_scores[id]+=[5,3,2,1][field.place(id)-1]
		cup_counted=true
	screen("cup",home)
	var last=cup_round==CUP_ROUTES.size()-1
	ui.heading("Cup complete" if last else "Round %d / 3"%(cup_round+1),home)
	var order=[0,1,2,3]
	order.sort_custom(func(a,b): return cup_scores[a]>cup_scores[b])
	for n in 4:
		var id=order[n]
		var y=136+99*n
		ui.panel(222,y,836,83,NAVY,11)
		var place=1
		for score in cup_scores:
			if score>cup_scores[id]: place+=1
		ui.text("P%d    %s"%[place,field.NAMES[id]],254,y,439,83,28,GOLD if id==0 else WHITE,0)
		ui.text("%d pts"%cup_scores[id],745,y,261,83,27,WHITE,2)
	ui.button("Home",224,564,350,85,home,BLUE)
	ui.focus_first=ui.button("New cup" if last else "Next race",610,564,445,85,start_cup if last else cup_next,GREEN)

func cup_next():
	cup_round+=1
	cup_start_round()

func advance():
	if data.stamps.size()==35:
		champion()
		return
	if profile.count(tier)==Run.COURSES.size():
		tier = mini(4,tier+1)
	suggest()
	start()

func settings():
	if page not in ["settings","about","graphics","posters","remove_poster","driving_aids","jamendo"]: prev_page=page
	screen("settings",settings_back)
	ui.heading("Settings",settings_back)
	ui.panel(50,112,1180,545,NAVY)
	var labels = ["Assisted cruise","Lane centring","Weaving traffic","Automatic lights","Reduced motion","Show hints","Spoken cues","Mute"]
	var ids = ["cruise","assist","weave","auto_lights","reduced","hints","voice","mute"]
	for i in ids.size():
		var key = ids[i]
		var b = ui.button(labels[i]+("     ON" if opts[key] else "     OFF"),83+(i%2)*373,143+floori(i/2.0)*85,353,63,toggle.bind(key),GREEN if opts[key] else "#335079","",20)
		b.disabled = run!=null and i<4
	ui.select("Race distance",Run.LENGTHS.map(func(m): return km(m)),Run.LENGTHS.find(int(opts.length_m)),847,133,335,func(i): opts.length_m=Run.LENGTHS[i]).disabled = run!=null
	ui.select("Maximum speed",Run.LIMITS.map(func(v): return "Full speed" if v==Run.FULL_SPEED else str(v)+" km/h"),Run.LIMITS.find(int(opts.limit)),847,218,335,func(i): opts.limit=Run.LIMITS[i]).disabled=run!=null
	ui.select("Random Free Roam speed",Run.RANDOM_SPEEDS.map(func(v): return str(v)+" km/h"),Run.RANDOM_SPEEDS.find(int(opts.random_speed)),847,303,335,func(i): opts.random_speed=Run.RANDOM_SPEEDS[i]).disabled=run!=null
	for j in 2:
		var id = ["sound","music"][j]
		var x=847+j*180
		ui.text(["Sound effects","Music"][j],x,394,155,28,18,WHITE,0)
		var slider = HSlider.new()
		slider.value = opts[id]
		slider.value_changed.connect(func(v): opts[id]=v)
		ui.place(slider,x,422,155,34)
	ui.button("Posters",85,488,214,46,open_posters,TEAL,"",19).disabled=run!=null
	ui.text(Sound.SONGS[sound.track][0],310,489,258,46,17,"#aceeff")
	ui.button("About",584,488,210,46,about,BLUE,"",20)
	var auto_slow_required=(run.level if run else tier)<2 or opts.assist
	ui.button("Auto slow    "+("ON" if opts.slow or auto_slow_required else "OFF"),439,555,355,70,toggle.bind("slow"),GREEN if opts.slow or auto_slow_required else BLUE,"",21).disabled=run!=null or auto_slow_required
	ui.button("Skip track",841,476,338,56,func(): sound.skip(); settings(),BLUE)
	ui.button("Graphics & voice",85,555,338,70,graphics,BLUE,"gear",21)
	ui.text("Lane centring includes auto slow." if opts.assist else "Auto slow is always on in Levels 1 and 2.",436,626,360,28,15)
	ui.button("Driving aids",897,30,290,60,driving_aids,TEAL,"",22)
	ui.button("Done",841,555,338,70,settings_back,GREEN)
	ui.button("Jamendo catalog",85,665,338,43,jamendo_screen,TEAL,"",20)

func refresh_jamendo():
	if page=="jamendo": jamendo_screen()

func jamendo_screen():
	screen("jamendo",settings)
	ui.heading("Jamendo catalog",settings)
	ui.panel(50,112,1180,545,NAVY)
	ui.text("Explore music on Jamendo. The game keeps playing its built-in soundtrack.",82,132,1116,44,23,WHITE,0)
	ui.text("Catalog metadata supplied by Jamendo.",82,181,650,31,18,WHITE,0)
	ui.select("Genre",jamendo.GENRES,jamendo.GENRES.find(jamendo.genre),556,181,300,func(i): jamendo.genre=jamendo.GENRES[i]).disabled=jamendo.busy
	ui.button("Browse",887,215,310,50,jamendo.browse,TEAL,"",21).disabled=jamendo.busy
	ui.text(jamendo.status,82,277,1116,43,19,"#aceeff",0)
	for i in jamendo.tracks.size():
		var item=jamendo.tracks[i]
		var y=325+i*53
		ui.text(item.name+" — "+item.artist,82,y,650,44,20,WHITE,0)
		ui.text(jamendo.license_label(item.license_url),739,y,187,44,15,"#aceeff",0)
		ui.button("Open on Jamendo",932,y,265,44,jamendo.open_track.bind(item.id),BLUE,"",18)
	ui.button("Back",887,602,310,45,settings,GREEN,"",21)

func driving_aids():
	screen("driving_aids",settings)
	ui.heading("Driving aids",settings)
	var names=["Junction help","Free Roam goals","Keyboard only"]
	var details=["Tap toward a World Tour turn, even at higher levels.","Try a timed pickup challenge during a free drive.","Hide the on-screen pedals and steering buttons."]
	for i in 3:
		var key=["junctions","goals","compact"][i]
		var y=162+125*i
		ui.button(names[i]+("   ON" if opts[key] else "   OFF"),96,y,365,70,change_aid.bind(key),GREEN if opts[key] else BLUE,"",22)
		ui.text(details[i],490,y,715,70,19,WHITE,0)
	ui.focus_first=ui.button("Back",440,573,400,72,settings,GREEN)

func change_aid(key):
	opts[key]=not opts[key]
	if run: run.opts[key]=opts[key]
	driving_aids()

func graphics():
	screen("graphics",settings)
	ui.heading("Graphics & voice",settings)
	ui.panel(174,121,932,520,NAVY)
	var quality=world.quality
	ui.text(quality.device,212,145,850,41,24,"#aceeff")
	ui.select("Graphics quality",quality.NAMES,int(opts.graphics),236,220,362,change_quality)
	var desc=["Automatic","Low","Balanced","High"][quality.tier]
	ui.text("Active   /   "+desc,620,233,412,50,23)
	var enabled=opts.blur and not opts.reduced and quality.tier>1
	ui.button("Motion blur   "+("ON" if opts.blur else "OFF"),236,319,363,64,change_blur,GREEN if enabled else BLUE,"",22)
	ui.text("Off in Reduced motion" if opts.reduced else ("Off on Low" if quality.tier==1 else "Follows driving speed"),610,319,425,64,21)
	ui.text("Spoken cue volume",232,410,363,56,22,WHITE,0)
	var speech=HSlider.new()
	speech.value=opts.speech
	speech.value_changed.connect(func(v): opts.speech=int(v))
	ui.place(speech,621,422,404,33)
	ui.text("Auto lowers graphics if the game slows down.",211,462,858,54,22)
	ui.button("Done",446,538,388,70,settings,GREEN)

func change_quality(i):
	opts.graphics=i
	if run: run.opts.graphics=i
	world.configure(i)
	graphics()

func change_blur():
	opts.blur=not opts.blur
	if run: run.opts.blur=opts.blur
	graphics()

func open_posters():
	preload("poster_menu.gd").show_menu(self)

func about():
	screen("about",settings)
	ui.heading("About",settings)
	ui.panel(285,159,710,402,NAVY)
	ui.wordmark(194,390)
	var hint=ui.text("Open the game website in your browser",323,309,634,37,19,"#aceeff")
	ui.button(WEBSITE,343,354,594,64,func():
		if OS.shell_open(WEBSITE) != OK:
			hint.text = "Enter this address in your browser to visit."
	,BLUE,"",24)
	ui.button("Developer website",343,449,344,60,func(): OS.shell_open("https://prateekdubey.in/"),TEAL,"",21)
	ui.button("GitHub",709,449,228,60,func(): OS.shell_open("https://github.com/indipranisha/raceitup-browser"),BLUE,"",21)

func toggle(key):
	opts[key] = not opts[key]
	if run: run.opts[key] = opts[key]
	if key=="voice": speak("Ready to drive")
	if key in ["voice","mute"] and (not opts.voice or opts.mute): DisplayServer.tts_stop()
	settings()
func settings_back():
	if not profile.save():
		save_failed(close_settings)
		return
	close_settings()

func close_settings():
	if run: pause()
	elif prev_page=="maps": maps()
	elif prev_page=="drive": drive_menu()
	else: home()

var show_last=false

func select_recent():
	record_index=maxi(0,data.records.keys().find(profile.recent_key))
	show_last=false

func precise_clock(ticks):
	var hundredths=roundi(ticks*100.0/60.0)
	return "%d:%02d.%02d"%[hundredths/6000,(hundredths/100)%60,hundredths%100]

func show_collection():
	if web_assets.pending(self,["tracks"],show_collection): return
	Collection.gallery(self)

func records():
	screen("records",home)
	ui.heading("Leaderboard",home)
	ui.button("Collection",511,36,219,55,show_collection,NAVY,"cup",21)
	ui.button("Personal",747,36,219,55,records,GREEN,"",22)
	ui.button("Global",979,36,220,55,players.global_board.bind(self),BLUE,"",22)
	ui.text(data.player+"   •   "+("Last drive" if show_last else "Personal bests"),143,87,607,32,20,"#a9deff",0,false)
	var ids = data.records.keys()
	if not ids:
		ui.text("Try Solo or Free Roam to set a record here",100,240,1080,70,37)
		ui.button("Drive",469,380,342,85,drive_menu,GREEN,"drive",35)
		return
	record_index = clampi(record_index,0,ids.size()-1)
	var record = data.records[ids[record_index]]
	ui.panel(98,125,1084,465,NAVY)
	ui.select("Drive",ids,record_index,144,144,759,func(i): record_index=i; records())
	var points=record.get("last",{}).get("score") if show_last else record.get("score",{}).get("value")
	ui.text("Last score" if show_last else "Best score",908,144,255,28,17,"#9cebf6")
	ui.text("%d pts"%points if points!=null else "—",908,173,255,44,25,"#ffe34b")
	var labels = {"time":"Best finish","split":"First 500 m","passes":"Near misses","peak":"Top km/h","average":"Average km/h","metres":"Distance","clean":"Clean distance","hits":"Fewest bumps","nitro":"Boost time"}
	var i = 0
	for metric in labels:
		var free_score=metric=="time" and " · Free · " in ids[record_index]
		var key="pickups" if free_score else metric
		var x = 128+(i%3)*348
		var y = 238+floori(i/3.0)*111
		ui.text("Collected" if free_score else ("Bumps" if show_last and key=="hits" else labels[key]),x,y,325,30,21,"#9cebf6")
		var stats = record.get(key)
		var value = "—"
		var total=record.get("last",{}).get(key) if show_last else stats.value if stats else null
		if total!=null and (key!="split" or total>0):
			value = precise_clock(total) if key in ["time","split","nitro"] else km(total) if key in ["metres","clean"] else "%.1f"%total if key in ["peak","average"] else str(int(total))
		ui.text(value,x,y+27,325,45,32)
		if stats and not show_last: ui.text(stats.car+"  •  "+stats.date,x,y+72,325,21,14,"#abd2ed")
		i+=1
	ui.button("Personal bests" if show_last else "Last drive",323,612,298,64,func(): show_last=not show_last; records(),BLUE)
	ui.button("Clear records",660,612,298,64,clear_prompt,RED)
func clear_prompt():
	screen("clear",records)
	ui.heading("Clear your records?",records)
	ui.text("Solo and Free Roam records reset. Computer results, medals and stamps stay.",78,205,1124,70,26)
	ui.button("Cancel",298,372,315,78,records,GREEN)
	ui.button("Clear",661,372,315,78,clear_records,RED)

func clear_records():
	var previous=data.records
	data.records={}
	if not profile.save():
		data.records=previous
		ui.text("Could not save. Records kept.",120,472,1040,56,25)
		return
	show_last=false
	record_index=0
	records()

func send_key(key,pressed):
	var e = InputEventKey.new()
	e.keycode=key
	e.pressed=pressed
	Input.parse_input_event(e)

func snap(label):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/"+label+".png"))

func smoke_press(id,action,down_now):
	var e=InputEventScreenTouch.new()
	e.index=id
	e.pressed=down_now
	e.position=pads[action].get_global_rect().get_center()
	_input(e)

func verify():
	await snap("home")
	maps()
	await snap("maps")
	settings()
	await snap("settings")
	graphics()
	await snap("graphics")
	settings()
	about()
	await snap("about")
	start()
	run.start = 0
	run.world = 8000
	smoke_press(0,"forward",true)
	smoke_press(1,"right",true)
	assert(down("forward",KEY_W) and down("right",KEY_D))
	smoke_press(0,"forward",false)
	assert(not down("forward",KEY_W) and down("right",KEY_D))
	smoke_press(1,"right",false)
	var modifier=InputEventKey.new()
	modifier.keycode=KEY_SHIFT
	modifier.pressed=true
	modifier.location=KEY_LOCATION_LEFT
	_input(modifier)
	modifier.location=KEY_LOCATION_RIGHT
	_input(modifier)
	modifier.pressed=false
	_input(modifier)
	assert(down("boost",KEY_SHIFT))
	modifier.location=KEY_LOCATION_LEFT
	_input(modifier)
	assert(not down("boost",KEY_SHIFT))
	send_key(KEY_W,true)
	await get_tree().create_timer(1.2).timeout
	await snap("chase")
	assert(run.speed>0)
	send_key(KEY_SHIFT,true)
	send_key(KEY_D,true)
	await get_tree().create_timer(0.29).timeout
	assert(run.boost and run.x> -5.25)
	send_key(KEY_SHIFT,false)
	send_key(KEY_D,false)
	await snap("boost")
	assert(world.blur.visible and world.blur.size.x>=1280)
	run.opts.reduced=true
	await snap("reduced")
	assert(not world.blur.visible)
	run.opts.reduced=false
	world.configure(1)
	await snap("low")
	assert(not world.blur.visible and not world.sun.shadow_enabled)
	world.configure(2)
	await snap("balanced")
	assert(world.blur.visible and world.sun.shadow_enabled)
	world.configure(0)
	var lamp_state=run.lamps
	send_key(KEY_L,true)
	send_key(KEY_H,true)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(run.lamps!=lamp_state)
	for v in [1,2,3]:
		send_key(KEY_V,true)
		send_key(KEY_V,false)
		await snap("view"+str(v))
	assert(opts.view==3)
	run.crash()
	run.recovery=175
	await snap("hit")
	pause()
	await snap("pause")
	resume()
	run.distance=run.finish_m-.001
	run.base=35.0
	run.recovery = 0
	keys[KEY_UP]=true
	await get_tree().physics_frame
	await get_tree().physics_frame
	await snap("result")
	home()
	records()
	await snap("records")
	show_last=true
	records()
	await snap("last-drive")
	show_last=false
	home()
	garage.open()
	await snap("garage")
	garage.steering_preview()
	assert(garage.world.car.wheels[0][0].rotation.y>0.0)
	garage.steering_preview()
	garage.steering_preview()
	garage.switch(1)
	garage.paint(Car.PALETTE[10])
	await snap("paint")
	garage.switch(2)
	assert(garage.TABS==["Car","Paint","Vinyl"])
	garage.add_mark("♥")
	assert(garage.marks().size()==2)
	garage.add_mark("★")
	assert(page=="question")
	garage.refresh()
	garage.undo()
	garage.add_mark("★")
	garage.move_mark(0)
	await snap("vinyl")
	garage.undo()
	garage.undo(true)
	for i in Car.TYPES.size():
		garage.update("model",i)
		for j in 3:
			garage.update("tyre",j)
			await RenderingServer.frame_post_draw
		await snap("body"+str(i))
	garage.update("model",0)
	garage.update("tyre",1)
	var img = Image.create(72,72,false,Image.FORMAT_RGBA8)
	img.fill(Color.GOLD)
	var path = ProjectSettings.globalize_path("res://../.tools/import-test.png")
	img.save_png(path)
	garage.select_part(12)
	garage.import_image(path)
	garage.adjust_crop(1)
	garage.adjust_crop(2)
	garage.adjust_crop(6)
	await snap("import")
	garage.adjust_crop(6)
	garage.adjust_crop(0)
	garage.accept_image()
	var uploaded=Marshalls.raw_to_base64(img.save_png_to_buffer())
	assert(garage.marks().back().image==uploaded)
	garage.art_library()
	await snap("library")
	garage.use_art(uploaded)
	assert(garage.marks().size()==2)
	garage.commit()
	var reload = Profile.new(profile.file)
	assert(reload.data.cars[0].vinyl["Roof"].back().image==uploaded)
	for j in Run.COURSES:
		route = j
		mode = true
		tier = 4
		data.slot=j
		opts.view = 0
		start()
		run.start=0
		run.world = 26000 if j==0 else 9000
		run.elapsed=610
		run.active=600
		run.distance=34
		await snap("map"+str(j))
		for body_view in [1,2,3,4,0]:
			drive_view=body_view
			await snap("drive%d-%d"%[j,body_view])
			if body_view==1: assert(world.cockpit.visible)
			if body_view==2: assert(world.hood.visible)
		if j==0:
			keys[KEY_UP]=true
			await get_tree().create_timer(1.2).timeout
			run.world=2200
			await snap("sunrise")
			run.world=0
			await snap("dawn")
			print("Mac render smoke FPS: ", Engine.get_frames_per_second())
		leave(home)
	print("VERIFY COMPLETE")
	await shutdown()
