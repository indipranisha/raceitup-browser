extends Node
const Car = preload("car.gd")
const Badge = preload("badges.gd")
const UI = preload("ui.gd")
const NAVY = UI.NAVY
const BLUE = UI.BLUE
const GREEN = UI.GREEN
const GOLD = UI.GOLD
const RED = UI.RED
const TEAL = UI.TEAL
const WHITE = UI.WHITE
const TABS = ["Car","Paint","Badge","Vinyl"]
var main
var ui
var world
var slot = 0
var d
var original
var history = []
var future = []
var tab = 0
var part = 0
var roof = false
var drag = false
var moved = false
var night = false
var layer_id = 0
var choices = []
var badge_theme = 0
var motif = 0
var badge_color = "#1468bc"
var pending_image = ""
var source_image
var crop_zoom=1.0
var crop_pos=Vector2(0.5,0.5)
var cutout=false
var preview_rect
var is_logo = false
var comparing = false
var linked = false
var lock_angle=0.0
var status

func setup(node):
	main = node
	ui = main.ui
	world = main.world

func open():
	tab = 0
	lock_angle=0.0
	night = false
	roof = false
	part = 0
	world.spin = 2.25
	load_slot(main.data.slot)

func load_slot(i):
	slot = int(i)
	original = main.data.cars[slot].duplicate(true)
	d = original.duplicate(true)
	history.clear()
	future.clear()
	refresh()

func slot_changed(i):
	if d!=original: question("Discard edits and switch cars?",load_slot.bind(i))
	else: load_slot(i)

func question(t,yes):
	main.screen("question",refresh)
	ui.heading(t,refresh)
	ui.button("Cancel",246,343,346,80,refresh,BLUE)
	ui.button("Continue",675,343,346,80,yes,RED)

func save():
	if d!=original: question("Save changes to your %s?"%Car.TYPES[int(d.model)],commit)
	else: commit()

func commit():
	var previous=main.data.slot
	main.data.cars[slot] = d.duplicate(true)
	main.data.slot = slot
	if not main.profile.save():
		main.data.cars[slot]=original.duplicate(true)
		main.data.slot=previous
		refresh()
		status.text="Save failed. Keep editing or try Done again."
		return
	main.home()

func cancel():
	if d!=original: question("Discard these changes?",main.home)
	else: main.home()

func remember():
	history.append(d.duplicate(true))
	if history.size()>40: history.pop_front()
	future.clear()

func undo(redo=false):
	var source = future if redo else history
	var dest = history if redo else future
	if source:
		dest.append(d.duplicate(true))
		d = source.pop_back()
		refresh()

func preview():
	world.display_car(original if comparing else d,part if tab==1 and not comparing else -1)
	world.showroom(true,roof)
	world.car.lights(night,false)
	world.car.roll(0.0,lock_angle)
	world.lighting(485 if night else 165)

func refresh():
	main.screen("garage",cancel)
	drag = false
	comparing = false
	preview()
	ui.button("",29,29,68,63,cancel,NAVY,"back")
	ui.panel(115,23,360,88,NAVY,19)
	var slots = []
	for i in main.data.cars.size():
		var design=d if slot==i else main.data.cars[i]
		var title=Car.TYPES[int(design.model)]
		if slots.has(title):
			title+=" · "+(design.name if design.name else design.body)
		slots.append(title)
	ui.select("My garage",slots,slot,134,27,320,slot_changed)
	ui.button("Undo",495,32,105,56,undo,NAVY,"",20).disabled = history.is_empty()
	ui.button("Redo",612,32,105,56,undo.bind(true),NAVY,"",20).disabled = future.is_empty()
	ui.panel(740,16,520,682,NAVY,28,3)
	for i in 4:
		ui.button(TABS[i],760+122*i,38,114,56,switch.bind(i),GREEN if i==tab else "#306096","",21)
	match tab:
		0: car_tab()
		1: paint_tab()
		2: badge_tab()
		3: vinyl_tab()
	status = ui.text("Drag to turn",76,529,589,42,21,WHITE)
	status.add_theme_constant_override("outline_size",7)
	status.add_theme_color_override("font_outline_color",Color(NAVY))
	for i in 4:
		ui.button(["Front","Side","Rear","Roof"][i],35+171*i,583,154,55,angle.bind(i),NAVY,"",21)
	var compare = ui.button("Hold to compare",61,651,256,44,Callable(),BLUE,"",18)
	compare.button_down.connect(func(): comparing=true; preview())
	compare.button_up.connect(func(): comparing=false; preview())
	ui.button("Day" if night else "Night",332,651,137,44,func(): night=not night; refresh(),NAVY,"",18)
	ui.button("Reset car",483,651,168,44,question.bind("Reset this car?",reset),RED,"",18)
	if tab==0:
		ui.button(["Turn tyres","Straighten","Other side"][int(lock_angle)],37,128,195,50,steering_preview,BLUE,"",18)
	elif tab in [2,3]:
		ui.button("Saved art",506,129,178,51,art_library,BLUE,"",19)
	ui.button("Done",767,604,466,68,save,GREEN,"",30)

func steering_preview():
	lock_angle= -1.0 if lock_angle==0 else (1.0 if lock_angle<0 else 0.0)
	world.spin=2.42
	roof=false
	refresh()

func reset():
	remember()
	d = Car.design(slot)
	refresh()

func angle(i):
	roof = i==3
	world.spin = [PI,PI/2.0,0,0][i]
	world.showroom(true,roof)

func animate(delta):
	if not get_viewport().gui_get_focus_owner() is LineEdit:
		if Input.is_key_pressed(KEY_Q): world.spin -= delta*2.2
		if Input.is_key_pressed(KEY_E): world.spin += delta*2.2
		world.car.rotation.y = world.spin

func interact(e):
	if e is InputEventKey and e.pressed and e.keycode in [KEY_LEFT,KEY_RIGHT] and not get_viewport().gui_get_focus_owner() is LineEdit:
		world.spin += 0.18 if e.keycode==KEY_RIGHT else -0.18
		get_viewport().set_input_as_handled()
		return true
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			drag = e.position.x<735 and e.position.y>120 and e.position.y<565
			moved = false
		elif drag:
			drag = false
			if not moved: pick(e.position)
			return true
	elif e is InputEventMouseMotion and drag:
		world.spin+=e.relative.x*0.012
		moved = true
		return true
	return false

func pick(pos):
	var cam=world.cam
	var hit=world.car.panel_at(cam.project_ray_origin(pos),cam.project_ray_normal(pos))
	if hit<0: return
	# The whole-body base coat has no vinyl slot.
	if tab==3 and hit==0: return
	part=hit
	layer_id=0
	if tab!=3: tab=1
	refresh()

func switch(i):
	tab = i
	if tab==3 and not part:
		select_part(1)
		return
	refresh()

func update(key,value):
	remember()
	if key=="model" and value==8 and d.model!=8: d.horn=Car.CRETA_SIGNATURE
	d[key]=value
	refresh()

func panel_names():
	return Car.OPEN_WHEEL_PARTS if d.model==6 else Car.PARTS

func car_tab():
	ui.select("Body shape",Car.TYPES,d.model,770,123,459,func(i): update("model",i))
	ui.select("Tyre size",["Small","Standard","Large"],d.tyre,770,223,223,func(i): update("tyre",i))
	ui.select("Finish",["Gloss","Metallic","Satin"],d.finish,1005,223,220,func(i): update("finish",i))
	ui.select("Horn",Car.HORNS,d.horn,770,321,290,func(i): update("horn",i); main.sound.horn(i))
	ui.button("Test",1074,346,150,51,func(): main.sound.horn(int(d.horn)),BLUE,"sound",19)
	ui.select("Glass tint",["Clear","Light","Medium","Dark"],d.tint,770,418,287,func(i): update("tint",i))
	color_picker(d.glass,1074,448,151,func(c): update("glass",c))
	ui.button("Racing stripes   "+("ON" if d.get("stripes",false) else "OFF"),770,521,454,52,update.bind("stripes",not d.get("stripes",false)),GREEN if d.get("stripes",false) else BLUE,"",21)

func color_picker(color,x,y,w,callback):
	var n = ColorPickerButton.new()
	n.edit_alpha = false
	n.color = Color(color)
	n.popup_closed.connect(func(): callback.call("#"+n.color.to_html(false)))
	ui.place(n,x,y,w,46)

func select_part(i):
	part = i
	layer_id = 0
	roof = part in [11,12]
	if part in [1,2,3,4,5,6,7,8]: world.spin = PI/2 if part%2 else -PI/2
	else: world.spin = PI if part==9 else 0
	refresh()

func paint_tab():
	ui.select("Paint a part",panel_names(),part,770,113,456,select_part)
	for i in 24:
		var col = Car.PALETTE[i]
		var chosen = d.parts.get(Car.PARTS[part],d.body)==col
		ui.button("✓" if chosen else "",770+(i%6)*77,209+floori(i/6.0)*65,65,52,paint.bind(col),col,"",25)
	ui.text("Custom",770,474,112,47,19,WHITE,0)
	color_picker(d.parts.get(Car.PARTS[part],d.body),880,474,95,paint)
	ui.button("Unlink" if linked else "Link pair",999,474,222,46,func(): linked=not linked; refresh(),GREEN if linked else BLUE,"",19).disabled = part<1 or part>8
	ui.button("Restore colour",770,536,452,44,paint.bind(""),BLUE,"",19)

func paint(col):
	remember()
	if part==0: d.body = col if col else original.body
	else:
		var targets = [part]
		if linked and part<=8: targets.append(part+1 if part%2 else part-1)
		for i in targets:
			if col: d.parts[Car.PARTS[i]]=col
			else: d.parts.erase(Car.PARTS[i])
	refresh()

func edit(key,t,x,w,limit):
	ui.text(t,x,115,w,25,17,"#a6d7fc",0)
	var n = LineEdit.new()
	n.max_length = limit
	n.text = d[key]
	n.placeholder_text = "Type here"
	n.add_theme_font_size_override("font_size",19)
	n.focus_entered.connect(remember)
	n.text_changed.connect(func(s): d[key]=s; preview())
	ui.place(n,x,145,w,50)

func badge_tab():
	edit("brand","Team name",770,216,20)
	edit("name","Windscreen",1000,228,12)
	ui.select("Badge shape",Badge.THEMES,badge_theme,770,216,163,func(i): badge_theme=i)
	ui.select("Motif",Badge.MOTIFS,motif,949,216,152,func(i): motif=i)
	color_picker(badge_color,1118,245,103,func(c): badge_color=c)
	ui.button("4 AI badges · offline",770,310,276,53,generate,BLUE,"",19)
	ui.button("Built-in",1059,310,162,53,builtin_badge,TEAL,"",19)
	for i in choices.size():
		var n = ui.button("",772+i*115,380,103,85,update.bind("logo",choices[i]),"#325578")
		n.icon = Car.texture(choices[i])
		n.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.add_theme_constant_override("icon_max_width",74)
	if not choices: ui.text("Team badge for the side windows",769,377,454,86,22,"#9deaff")
	ui.button("Upload logo",770,488,225,51,upload.bind(true),TEAL,"",20)
	ui.button("No team badge",1006,488,215,51,update.bind("logo",""),BLUE,"",20)
	ui.button("Use initials",770,549,225,42,update.bind("logo","initials"),BLUE,"",17)
	ui.button("Clear artwork",1006,549,215,42,clear_art,RED,"",17)
	ui.panel(36,128,322,61,NAVY,15)
	var emblem=TextureRect.new()
	emblem.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	emblem.texture=Car.BRAND_LOGO
	emblem.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ui.place(emblem,48,135,42,47)
	ui.text(Car.BUMPER_TEXT,96,133,248,29,19,WHITE,0)
	ui.text("Fixed on your car",96,160,248,22,15,"#a6d7fc",0)
	if d.logo and d.logo!="initials":
		var logo=TextureRect.new()
		logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		logo.texture=Car.texture(d.logo)
		logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ui.place(logo,36,203,80,80)

func builtin_badge():
	update("logo",Badge.render(Badge.builtin(badge_theme,motif,badge_color.trim_prefix("#"))))

# Build the library from saved copies and current edits. Index by content,
# never by the original local filename or a path on someone else's computer.
func saved_art():
	var library={}
	for i in main.data.cars.size():
		var car=d if i==slot else main.data.cars[i]
		var images=[]
		if car.logo not in ["","initials"]: images.append(car.logo)
		for panel in car.vinyl.values():
			for mark in panel:
				if mark.has("image"): images.append(mark.image)
		for image in images:
			var id=image.sha256_text()
			if not library.has(id): library[id]={"image":image,"cars":[]}
			var title=Car.TYPES[int(car.model)]
			if title not in library[id].cars: library[id].cars.append(title)
	return library.values()

func art_library(page=0):
	main.screen("library",refresh)
	ui.heading("Choose a badge" if tab==2 else "Choose a sticker",refresh)
	var items=saved_art()
	ui.panel(88,120,1104,465,NAVY)
	if not items:
		ui.text("Upload a picture or make a badge to use it here.",99,248,1082,80,28)
	for index in range(page*10,mini(page*10+10,items.size())):
		var item=items[index]
		var x=119+210*(index%5)
		var y=144+218*((index%10)/5)
		var button=ui.button("",x,y,192,158,use_art.bind(item.image),"#325578")
		button.icon=Car.texture(item.image)
		button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_constant_override("icon_max_width",124)
		ui.text(" · ".join(item.cars),x,y+160,192,33,18)
	ui.button("Previous",163,611,270,65,art_library.bind(page-1),BLUE).disabled=page==0
	ui.button("Cancel",505,611,270,65,refresh,NAVY)
	ui.button("Next",847,611,270,65,art_library.bind(page+1),BLUE).disabled=items.size()<=(page+1)*10

func use_art(image):
	if tab==2: update("logo",image)
	else: add_mark("",image)

func clear_art():
	var count=0
	for marks_list in d.vinyl.values(): count+=marks_list.size()
	question("Clear badge and %d stickers from %s?"%[count,Car.TYPES[int(d.model)]],func():
		remember()
		d.logo=""
		d.vinyl={}
		refresh())
	ui.text("Other cars keep their copies. You can undo before saving.",100,222,1080,66,25)

func generate():
	choices.clear()
	for j in 4:
		choices.append(Badge.render(Badge.generate(badge_theme,motif,badge_color.trim_prefix("#"))))
	refresh()

func upload(logo):
	is_logo = logo
	if OS.has_feature("web"):
		preload("browser_upload.gd").choose(self,import_image,5)
		return
	var dialog = FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.filters = PackedStringArray(["*.jpg, *.jpeg, *.webp, *.png ; Images"])
	dialog.use_native_dialog = true
	dialog.file_selected.connect(import_image)
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered_ratio(0.7)

func import_image(path):
	var f = FileAccess.open(path,FileAccess.READ)
	if not path.get_extension().to_lower() in ["png","jpg","jpeg","webp"]:
		status.text="Choose PNG, JPEG or WebP"
		return
	if not f or f.get_length()>5*1024*1024:
		status.text="Choose an image under 5 MB"
		return
	var img = Image.load_from_file(path)
	if not img or img.is_empty() or maxi(img.get_width(),img.get_height())>4096:
		status.text="Choose a valid image up to 4096 pixels"
		return
	source_image=img
	cutout=false
	crop_zoom=1.0
	crop_pos=Vector2(0.5,0.5)
	main.screen("image",refresh)
	ui.heading("Use this picture?",refresh)
	ui.panel(235,117,810,448,NAVY)
	preview_rect = TextureRect.new()
	preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ui.place(preview_rect,269,161,350,350)
	ui.button("Full",661,152,154,56,adjust_crop.bind(0),BLUE)
	ui.button("Zoom",830,152,154,56,adjust_crop.bind(1),BLUE)
	for i in 4:
		ui.button(["Left","Right","Up","Down"][i],661+169*(i%2),229+floori(i/2.0)*67,154,52,adjust_crop.bind(i+2),BLUE,"",19)
	ui.button("Toggle background",661,377,323,61,adjust_crop.bind(6),TEAL,"",19)
	ui.text("Use a plain background for cutouts",637,457,370,57,16)
	ui.button("Cancel",297,588,295,78,refresh,BLUE)
	ui.button("Use",663,588,295,78,accept_image,GREEN)
	adjust_crop(0)

func adjust_crop(which):
	if which==0:
		crop_zoom=1.0
		crop_pos=Vector2(0.5,0.5)
	if which==1: crop_zoom=1.25 if crop_zoom>=3.0 else crop_zoom+0.25
	if which==6: cutout=not cutout
	if which in [2,3,4,5]:
		crop_zoom=maxf(1.25,crop_zoom)
		crop_pos=(crop_pos+[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN][which-2]*0.15).clamp(Vector2.ZERO,Vector2.ONE)
	var img=source_image.duplicate()
	if crop_zoom>1:
		var edge=maxi(1,roundi(mini(img.get_width(),img.get_height())/crop_zoom))
		var offset=Vector2(img.get_size()-Vector2i(edge,edge))*crop_pos
		img=img.get_region(Rect2i(Vector2i(offset),Vector2i(edge,edge)))
	var longest=maxi(img.get_width(),img.get_height())
	if longest>384: img.resize(maxi(1,img.get_width()*384/longest),maxi(1,img.get_height()*384/longest),Image.INTERPOLATE_LANCZOS)
	if cutout:
		img.convert(Image.FORMAT_RGBA8)
		var bg=img.get_pixel(0,0)
		for x in img.get_width():
			for y in img.get_height():
				var c=img.get_pixel(x,y)
				c.a*=smoothstep(0.065,0.18,Vector3(c.r-bg.r,c.g-bg.g,c.b-bg.b).length())
				img.set_pixel(x,y,c)
	pending_image=Marshalls.raw_to_base64(img.save_png_to_buffer())
	preview_rect.texture=ImageTexture.create_from_image(img)

func accept_image():
	if is_logo: update("logo",pending_image)
	else: add_mark("",pending_image)
	pending_image=""

func marks():
	return d.vinyl.get(Car.PARTS[part],[])

func vinyl_tab():
	if not part: part = 1
	ui.select("Sticker panel",panel_names().slice(1),part-1,769,105,294,func(i): select_part(i+1))
	ui.button("Upload",1075,132,148,48,upload.bind(false),TEAL,"",19)
	for j in 32:
		var n = ui.button(Car.ICONS[j],770+(j%8)*58,197+floori(j/8.0)*43,49,36,add_mark.bind(Car.ICONS[j]),"#31618a","",21)
		n.add_theme_font_override("font",UI.BODY)
	layer_id = clampi(layer_id,0,maxi(0,marks().size()-1))
	for j in 2:
		ui.button("Layer %d"%(j+1),770+j*121,378,110,44,func(): layer_id=j; refresh(),GREEN if layer_id==j else BLUE,"",16).disabled = j>=marks().size()
	ui.button("Remove",1015,378,208,44,remove_mark,RED,"",18).disabled=marks().is_empty()
	if not marks(): return
	for j in 10:
		var titles = ["Left","Right","Up","Down","Turn","Smaller","Bigger","Flip","Order","Mirror"]
		ui.button(titles[j],771+(j%5)*92,439+floori(j/5.0)*51,85,43,move_mark.bind(j),BLUE,"",15)
	if not marks()[layer_id].has("image"):
		ui.text("Colour",773,544,100,39,18,WHITE,0)
		color_picker(marks()[layer_id].color,880,540,126,func(c): remember(); marks()[layer_id].color=c; refresh())
	if d.model==4 and part==11:
		ui.button("Move to roof",1018,540,205,46,move_to_roof,TEAL,"",18)

func move_to_roof():
	var roof_marks=d.vinyl.get("Roof",[])
	if roof_marks.size()>=2:
		status.text="Remove a roof sticker first"
		return
	remember()
	roof_marks.append(marks().pop_at(layer_id))
	d.vinyl["Roof"]=roof_marks
	select_part(12)

func add_mark(symbol,image=""):
	var m = {"symbol":symbol,"scale":0.55,"angle":0,"x":0.0,"y":0.0,"flip":false,"color":"#ffdd33"}
	if image: m.image = image
	put_mark(m,part)

func put_mark(mark,dest,force=false):
	var arr = d.vinyl.get(Car.PARTS[dest],[])
	if arr.size()>=2 and not force:
		question("Replace layer %d on %s?"%[layer_id+1,panel_names()[dest]],put_mark.bind(mark,dest,true))
		return
	remember()
	if force: arr[layer_id] = mark
	else:
		arr.append(mark)
		layer_id = arr.size()-1
	d.vinyl[Car.PARTS[dest]] = arr
	part = dest
	refresh()

func remove_mark():
	remember()
	marks().remove_at(layer_id)
	refresh()

func move_mark(i):
	var m = marks()[layer_id]
	if i==9:
		if part>8:
			status.text="Choose a door or fender to mirror"
			return
		var copy = m.duplicate()
		copy.flip = not copy.flip
		copy.x *= -1
		put_mark(copy,part+1 if part%2 else part-1)
		return
	remember()
	match i:
		0: m.x -= 0.07
		1: m.x += 0.07
		2: m.y += 0.07
		3: m.y -= 0.07
		4: m.angle = (int(m.angle)+15)%360
		5: m.scale = maxf(0.2,m.scale-0.08)
		6: m.scale = minf(0.72,m.scale+0.08)
		7: m.flip = not m.flip
		8:
			marks().reverse()
			layer_id = marks().size()-1-layer_id
	var limit = 0.49-m.scale*0.6
	m.x = clampf(m.x,-limit,limit)
	m.y = clampf(m.y,-limit,limit)
	refresh()
