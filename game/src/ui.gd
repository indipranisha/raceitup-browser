extends Control
const NAVY = "#102c50"
const BLUE = "#1767ca"
const GOLD = "#ffb316"
const GREEN = "#059765"
const RED = "#e84536"
const WHITE = "#ffffff"
const INK = "#163154"
const TEAL = "#00a5ac"
const FONT = preload("res://assets/russo.ttf")
const BODY = preload("res://assets/nunito.ttf")
const ICONS = {
"selected":'<circle cx="32" cy="32" r="29" fill="#09152c" stroke="white" stroke-width="4"/><path d="M16 32L27 43L48 21" stroke="white" stroke-width="8" stroke-linecap="round" stroke-linejoin="round" fill="none"/>',
"player":'<circle cx="32" cy="18" r="13"/><path d="M6 57C6 27 58 27 58 57Z"/>',
"update":'<path d="M32 8V40M17 27L32 42L47 27M9 41V54H55V41" fill="none" stroke="white" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>',
"shuffle":'<path d="M6 17H15C30 17 32 47 47 47H51M6 47H15C30 47 32 17 47 17H51" fill="none" stroke="white" stroke-width="6" stroke-linecap="round"/><path d="M46 5L61 17L46 29ZM46 35L61 47L46 59Z"/>',
"drive":'<path d="M16 10 Q16 5 22 8 L54 28 Q59 32 54 36 L22 56 Q16 59 16 53Z"/>',
"car":'<path d="M6 28L12 23L18 10H46L52 23L58 28V52H49V47H15V52H6Z"/><path fill="#f08818" d="M18 23L22 15H42L46 23Z"/><circle fill="#f08818" cx="17" cy="34" r="5"/><circle fill="#f08818" cx="47" cy="34" r="5"/>',
"map":'<path d="M4 16L20 8V48L4 56ZM24 8L40 16V56L24 48ZM44 16L60 8V48L44 56Z"/>',
"cup":'<path d="M15 6H49V11H60Q60 33 46 33Q43 40 35 42V50H46V57H18V50H29V42Q21 40 18 33Q4 33 4 11H15ZM15 17H10Q11 26 16 27ZM49 17L48 27Q53 26 54 17Z" fill-rule="evenodd"/>',
"sound":'<path d="M5 23H16L32 10V54L16 41H5Z"/><path d="M40 20Q52 32 40 44M47 10Q68 32 47 54" fill="none" stroke="white" stroke-width="5"/>',
"mute":'<path d="M5 23H16L32 10V54L16 41H5Z"/><path d="M40 22L58 40M40 40L58 22" stroke="white" stroke-width="5"/>',
"gear":'<path d="M26 3H38L40 11L45 13L53 10L59 21L53 27V37L59 43L53 54L45 51L40 53L38 61H26L24 53L19 51L11 54L5 43L11 37V27L5 21L11 10L19 13L24 11Z"/><circle cx="32" cy="32" r="11" fill="#102c50"/>',
"back":'<path d="M29 6L3 32L29 58V40H58V24H29Z"/>',
"camera":'<path d="M6 17H18L24 9H40L46 17H58V53H6Z"/><circle cx="32" cy="34" r="12" fill="#102c50"/>',
"pause":'<path d="M13 9H27V55H13ZM37 9H51V55H37Z"/>',
"lamp":'<path d="M35 10Q62 10 62 32Q62 54 35 54Q25 32 35 10ZM4 14H25V20H4ZM4 29H24V35H4ZM4 44H25V50H4Z"/>',
"next":'<path d="M35 6L61 32L35 58V40H6V24H35Z"/>',
"flag":'<path d="M8 5H14V59H8ZM17 7H54V36H17Z"/><path fill="#1767ca" d="M17 7H29V21H17ZM41 7H54V21H41ZM29 21H41V36H29Z"/>',
"boost":'<path fill="#102c50" d="M30 4H52L38 25H54L14 61L25 36H10Z"/>'
}
var textures = {}
var on_press = Callable()
var focus_first
var touch_web = OS.has_feature("web") and DisplayServer.is_touchscreen_available()
var touch_controls = touch_web or OS.has_feature("android")
func _ready():
	size = Vector2(1280,720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func clear():
	for n in get_children():
		# A touch release can still be traversing this control when it changes screens.
		if OS.has_feature("web"):
			n.hide()
		else:
			remove_child(n)
		n.queue_free()
	focus_first = null

func skin(color,r=18,border=0,shadow=0):
	var s = StyleBoxFlat.new()
	s.bg_color = Color(color)
	s.set_corner_radius_all(r)
	s.set_border_width_all(border)
	s.border_color = Color("#ffffff")
	s.shadow_size = 1 if shadow else 0
	s.shadow_offset = Vector2(0,shadow)
	s.shadow_color = Color(color).darkened(0.39)
	return s

func place(n,x,y,w,h):
	add_child(n)
	n.position = Vector2(x,y)
	n.size = Vector2(w,h)
	if touch_web and n is LineEdit:
		# A native input receives the tap directly, as required by iOS Safari.
		var keyboard=JavaScriptBridge.get_interface("raceitupKeyboard")
		if keyboard:
			var callback=JavaScriptBridge.create_callback(func(args):
				if args[0]=="focus":
					n.focus_entered.emit()
				elif args[0]=="input":
					n.text=str(args[1])
					n.text_changed.emit(n.text)
				elif args[0]=="submit":
					n.text_submitted.emit(n.text))
			n.set_meta("web_input",callback)
			var field=keyboard.add(x/size.x,y/size.y,w/size.x,h/size.y,n.text,n.placeholder_text,n.max_length,callback)
			n.tree_exiting.connect(func(): field.remove())
	return n

func panel(x,y,w,h,color=NAVY,r=24,b=0):
	var n = Panel.new()
	n.mouse_filter = MOUSE_FILTER_IGNORE
	n.add_theme_stylebox_override("panel",skin(color,r,b))
	return place(n,x,y,w,h)

func text(t,x,y,w,h,z=24,color=WHITE,align=1,bold=true):
	var n = Label.new()
	n.text = str(t)
	n.add_theme_font_override("font",FONT if bold else BODY)
	n.add_theme_font_size_override("font_size",z)
	n.add_theme_color_override("font_color",Color(color))
	n.horizontal_alignment = align
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.clip_text = true
	n.mouse_filter = MOUSE_FILTER_IGNORE
	return place(n,x,y,w,h)

func icon(key):
	if not textures.has(key):
		var img = Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64" fill="white">'+ICONS[key]+'</svg>',2.0)
		textures[key] = ImageTexture.create_from_image(img)
	return textures[key]

func button(t,x,y,w,h,action,col=BLUE,symbol="",z=24):
	var n = Button.new()
	n.text = t
	n.clip_text = true
	n.add_theme_font_override("font",FONT)
	n.add_theme_font_size_override("font_size",z)
	n.add_theme_color_override("font_color",Color.WHITE)
	n.add_theme_color_override("font_hover_color",Color.WHITE)
	n.add_theme_color_override("font_pressed_color",Color.WHITE)
	n.add_theme_color_override("font_focus_color",Color.WHITE)
	n.add_theme_constant_override("outline_size",2)
	n.add_theme_color_override("font_outline_color",Color("#00000035"))
	if symbol:
		n.icon = icon(symbol)
		n.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if not t else HORIZONTAL_ALIGNMENT_LEFT
		n.expand_icon = true
		n.add_theme_constant_override("icon_max_width",int(h*0.54))
		n.add_theme_constant_override("h_separation",6)
	var radius = int(min(h*0.38,27))
	for state in ["normal","hover","pressed","disabled"]:
		var bg = Color(col)
		if state=="hover": bg = bg.lightened(0.10)
		if state=="pressed": bg = bg.darkened(0.15)
		if state=="disabled": bg = Color("#73859a")
		var s = skin(bg,radius,3 if h>=60 else 0,0 if state=="pressed" else (6 if h>=60 else 3))
		s.content_margin_left = 20 if symbol and t else 4
		s.content_margin_right = 7 if symbol and t else 4
		n.add_theme_stylebox_override(state,s)
	var focus = skin("#00000000",radius,4)
	focus.border_color = Color("#ffdd45")
	n.add_theme_stylebox_override("focus",focus)
	n.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	n.pressed.connect(func():
		if on_press.is_valid(): on_press.call()
		if action.is_valid(): action.call())
	if not focus_first: focus_first = n
	return place(n,x,y,w,h)

func heading(t,back):
	panel(0,0,1280,720,"#071c3ab9",0)
	button("",40,27,72,64,back,NAVY,"back")
	text(t,137,18,960,84,45,WHITE,0)

func select(t,options,index,x,y,w,action):
	text(t,x,y,w,27,17,"#a6d7fc",0)
	var n = OptionButton.new()
	for item in options: n.add_item(str(item))
	n.selected = index
	n.add_theme_font_override("font",FONT)
	n.add_theme_font_size_override("font_size",20)
	n.get_popup().add_theme_font_size_override("font_size",20)
	n.add_theme_stylebox_override("normal",skin("#265581",11))
	n.add_theme_color_override("font_color",Color.WHITE)
	n.item_selected.connect(action)
	return place(n,x,y+29,w,45)

func wordmark(y,width):
	var logo = TextureRect.new()
	logo.texture = preload("res://assets/wordmark.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = MOUSE_FILTER_IGNORE
	return place(logo,(1280-width)/2.0,y,width,width*110.0/570.0)

func title():
	panel(397,25,486,119,"#09152cf5",26)
	wordmark(43,444)
