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
"rivals":'<path d="M19 22L23 10H41L45 22V34H19ZM24 21H40L38 15H26Z M1 38L6 26H15V33H10L8 38H15V52H1ZM49 26H58L63 38V52H49V38H56L54 33H49ZM18 49L23 37H41L46 49V60H18ZM24 48H40L38 42H26Z" fill-rule="evenodd"/>',
"reverse":'<path d="M10 20L32 42L54 20M9 55H55" fill="none" stroke="white" stroke-width="7"/>',
"brake":'<g stroke="white" stroke-width="5" fill="none"><circle cx="32" cy="32" r="18"/><path d="M12 12Q-4 32 12 52M52 12Q68 32 52 52M32 21V35M32 39V44"/></g>',
"accelerate":'<path d="M10 33L32 12L54 33M10 53L32 32L54 53" fill="none" stroke="white" stroke-width="8"/>',
"right":'<path d="M31 9L54 32L31 55M10 9L33 32L10 55" fill="none" stroke="white" stroke-width="8"/>',
"left":'<path d="M33 9L10 32L33 55M54 9L31 32L54 55" fill="none" stroke="white" stroke-width="8"/>',
"resume":'<path d="M15 6L56 32 15 58Z"/>',
"home":'<path d="M2 31L32 5 62 31 57 37 32 16 7 37ZM12 36L32 20 52 36V57H38V41H26V57H12Z"/>',
"restart":'<path d="M13 26A21 21 0 1 1 14 45" fill="none" stroke="white" stroke-width="7"/><path d="M4 9L5 33L28 27Z"/>',
"globe":'<g fill="none" stroke="white" stroke-width="4.5"><circle cx="32" cy="32" r="26"/><ellipse cx="32" cy="32" rx="12" ry="26"/><path d="M8 23H56M8 41H56"/></g>',
"horn":'<g fill="none" stroke="white" stroke-width="5" stroke-linejoin="round"><path d="M5 26H16L37 12V50L16 36H5ZM12 36L16 52H24L20 39M45 21Q53 31 45 41M52 13Q67 31 52 49"/></g>',
"selected":'<circle cx="32" cy="32" r="29" fill="#09152c" stroke="white" stroke-width="4"/><path d="M16 32L27 43L48 21" stroke="white" stroke-width="8" stroke-linecap="round" stroke-linejoin="round" fill="none"/>',
"player":'<g fill="none" stroke="white" stroke-width="5"><circle cx="32" cy="19" r="12"/><path d="M10 56C10 32 54 32 54 56Z"/></g>',
"update":'<path d="M32 8V40M17 27L32 42L47 27M9 41V54H55V41" fill="none" stroke="white" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>',
"shuffle":'<path d="M6 17H15C30 17 32 47 47 47H51M6 47H15C30 47 32 17 47 17H51" fill="none" stroke="white" stroke-width="6" stroke-linecap="round"/><path d="M46 5L61 17L46 29ZM46 35L61 47L46 59Z"/>',
"drive":'<circle cx="32" cy="32" r="26" fill="none" stroke="white" stroke-width="6"/><path d="M6 23Q32 31 58 23V32Q38 32 36 57H28Q26 32 6 32Z"/><circle cx="32" cy="33" r="4" fill="#0a1b31"/>',
"car":'<path fill-rule="evenodd" d="M5 26H11L18 11H46L53 26H59V32L56 34V55H46V49H18V55H8V34L5 32ZM17 26H47L42 16H22ZM13 33V39H25V36ZM51 33L39 36V39H51ZM23 45H41L39 41H25Z"/>',
"map":'<path d="M4 16L20 8V48L4 56ZM24 8L40 16V56L24 48ZM44 16L60 8V48L44 56Z"/>',

"sound":'<path d="M5 23H16L32 10V54L16 41H5Z"/><path d="M40 20Q52 32 40 44M47 10Q68 32 47 54" fill="none" stroke="white" stroke-width="5"/>',
"mute":'<path d="M5 23H16L32 10V54L16 41H5Z"/><path d="M40 22L58 40M40 40L58 22" stroke="white" stroke-width="5"/>',
"gear":'<path d="M26 3H38L40 11L45 13L53 10L59 21L53 27V37L59 43L53 54L45 51L40 53L38 61H26L24 53L19 51L11 54L5 43L11 37V27L5 21L11 10L19 13L24 11Z"/><circle cx="32" cy="32" r="11" fill="#12161f"/>',
"back":'<path d="M29 6L3 32L29 58V40H58V24H29Z"/>',
"camera":'<g fill="none" stroke="white" stroke-width="5" stroke-linejoin="round"><path d="M6 18H19L24 10H40L45 18H58V54H6Z"/><circle cx="32" cy="35" r="11"/></g>',
"pause":'<path d="M20 10V54M44 10V54" stroke="white" stroke-width="9"/>',
"lamp":'<g fill="none" stroke="white" stroke-width="5"><path d="M33 12C68 12 68 52 33 52Q24 32 33 12Z"/><path d="M4 17H23M4 32H21M4 47H23"/></g>',
"next":'<path d="M35 6L61 32L35 58V40H6V24H35Z"/>',
"flag":'<path d="M6 5H12V60H6Z"/><path fill-rule="evenodd" d="M15 7H59V43H15ZM19 11V20H31V11ZM43 11V20H55V11ZM31 20V30H43V20ZM19 30V39H31V30ZM43 30V39H55V30Z"/>',
"boost":'<path d="M30 4H52L38 25H54L14 61L25 36H10Z"/>'
}
var textures = {}
var on_press = Callable()
var focus_first
var touch_web = OS.has_feature("web") and DisplayServer.is_touchscreen_available()
var touch_controls = touch_web or OS.has_feature("android")
func _ready():
	setup_fonts()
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
	if key=="cup": return preload("res://assets/collectibles/cup.png")
	if not textures.has(key):
		var img = Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64" fill="white">'+ICONS[key]+'</svg>',3.0)
		img.generate_mipmaps()
		textures[key] = ImageTexture.create_from_image(img)
	return textures[key]

const GRAPHITE = "#12161f"
const PAPER = "#f5f7fa"
const FLARE = "#ff6543"
const RIM = "#525965"

# Draw the two race stripes in canvas coordinates so they stay crisp at any scale.
class ActionButton extends Button:
	var stripes=false
	func _draw():
		if not stripes or disabled: return
		var end=Vector2(size.x-20,size.y-9)
		var height=minf(24,size.y*.23)
		var color=Color(GRAPHITE) if is_pressed() else Color(FLARE)
		for i in 2:
			var foot=end-Vector2(i*9,0)
			draw_line(foot,foot+Vector2(height*.42,-height),color,5,true)

var display_font=FontVariation.new()
var control_font=FontVariation.new()

func setup_fonts():
	display_font.base_font=FONT
	display_font.variation_transform=Transform2D(Vector2(1,.16),Vector2(0,1),Vector2.ZERO)
	display_font.spacing_glyph=1
	control_font.base_font=BODY
	control_font.variation_opentype={"weight":850}

func button(t,x,y,w,h,action,col=BLUE,symbol="",z=24):
	var n = ActionButton.new()
	n.text = t
	n.clip_text = true
	var swatch = symbol=="selected" or (not t and not symbol and w==65)
	var pedal = symbol in ["brake","reverse","accelerate"]
	var primary = col in [GREEN,GOLD] and not swatch
	var hero = symbol in ["drive","resume","accelerate"] or (symbol=="flag" and primary and h>80)
	var headline = hero or symbol in ["shuffle","car","flag","map","globe","restart","home"] or pedal or (symbol=="gear" and t and z>=25)
	n.stripes=hero
	n.text=t.to_upper() if headline else t
	n.add_theme_font_override("font",display_font if headline else control_font)
	n.add_theme_font_size_override("font_size",z)
	n.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var icon_size=roundi(h*(.75 if symbol=="cup" else .48))
	var inset=5
	if symbol:
		n.icon = icon(symbol)
		n.expand_icon = true
		n.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if not t or pedal else HORIZONTAL_ALIGNMENT_LEFT
		if pedal:
			n.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
			icon_size=roundi(h*.39)
		elif t:
			icon_size=mini(icon_size,roundi(z*1.48))
			# Centre the icon and its caption as one unit.
			var font=n.get_theme_font("font")
			var width=font.get_string_size(n.text,HORIZONTAL_ALIGNMENT_LEFT,-1,z).x
			var gap=roundi(z*.5)
			inset=maxi(6,floori((w-width-icon_size-gap)*.5))
			n.alignment=HORIZONTAL_ALIGNMENT_LEFT
			n.add_theme_constant_override("h_separation",gap)
		n.add_theme_constant_override("icon_max_width",icon_size)
	var base=Color(PAPER if primary else GRAPHITE)
	var ink=Color(GRAPHITE if primary else PAPER)
	var accent=symbol in ["boost","brake"] or col==RED
	var pictogram=Color(FLARE) if accent else ink
	if swatch or not symbol: pictogram=Color.WHITE
	if col==RED and not swatch and not symbol: ink=Color("#ff927b")
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		var focus=state=="focus"
		var pressed=state in ["pressed","hover_pressed"]
		var bg=base
		var edge=Color("#ffffff" if primary else RIM)
		var text_color=ink
		var icon_color=pictogram
		if state=="hover":
			bg=Color("#ffffff" if primary else "#242b38")
			edge=Color(FLARE if primary else "#b9c3d2")
		if pressed:
			bg=Color(FLARE)
			edge=bg
			text_color=Color(GRAPHITE)
			icon_color=text_color
		if swatch:
			bg=Color(col)
			edge=Color.WHITE if state!="normal" or symbol else bg.lightened(.18)
			icon_color=Color.WHITE
		if state=="disabled":
			bg=Color("#20252e")
			edge=Color("#343b46")
			text_color=Color("#9199a5")
			icon_color=text_color
		n.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",text_color)
		n.add_theme_color_override("icon_"+state+"_color",Color.WHITE if symbol=="cup" else icon_color)
		var s=skin(Color.TRANSPARENT if focus else bg,6 if swatch else 2,2 if focus or swatch else 1)
		if not swatch:
			var cut=clampi(roundi(h*.15),5,15)
			s.corner_radius_top_left=cut
			s.corner_radius_bottom_right=cut
			s.corner_detail=1
		s.border_color=Color(FLARE) if focus else edge
		if focus: s.set_expand_margin_all(3)
		s.content_margin_left=inset
		s.content_margin_right=5
		s.content_margin_top=roundi(h*.14) if pedal else 2
		s.content_margin_bottom=roundi(h*.1) if pedal else 2
		n.add_theme_stylebox_override(state,s)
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
	for state in ["normal","hover","pressed","focus"]:
		var field=skin(GRAPHITE if state=="normal" else "#242b38",4,1)
		field.border_color=Color(FLARE if state=="focus" else RIM)
		field.content_margin_left=10
		n.add_theme_stylebox_override(state,field)
	n.add_theme_color_override("font_color",Color.WHITE)
	n.item_selected.connect(action)
	return place(n,x,y+29,w,45)

func wordmark(y,width):
	var logo = TextureRect.new()
	logo.texture = preload("res://assets/wordmark.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = MOUSE_FILTER_IGNORE
	var x=(1280-width)/2.0
	place(logo,x,y,width,width*110.0/570.0)
	# The foot of the U is centered 78.6% across the wordmark.
	var version="V "+str(ProjectSettings.get_setting("application/config/version"))
	var font_size=clampi(roundi(width*0.037),13,17)
	while FONT.get_string_size(version,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width*0.15 and font_size>9:
		font_size-=1
	text(version,x+width*0.706,y+width*0.148,width*0.16,font_size+5,font_size)
	return logo

func title():
	panel(397,25,486,119,"#09152cf5",26)
	wordmark(43,444)
