extends RefCounted
const Art=preload("pickup_view.gd")
const Run=preload("run.gd")
const UI=preload("ui.gd")
const FOIL=preload("foil.gdshader")
const TINT=["ffad77","ff5576","4de4ab","be97ff","89ddff","52baff","ff80bc","ff6949","ffd053","ffbf54"]
const SERIES=[0,1,2,3,4,6,7,5,Art.STAR,Art.CUP]

static func title(id):
	if id==Art.CUP: return "Race trophy"
	if id==Art.STAR: return "Tour star"
	return Run.Pickups.NAMES[id]

static func origin(id):
	if id==Art.CUP: return "Race finish"
	return Run.MAPS[5 if id==Art.STAR else id]

# Read existing bests rather than counting a record multiple times across
# different difficulties, control settings, race lengths or Free Roam.
static func bests(records,book={}):
	var counts=[]
	counts.resize(SERIES.size())
	counts.fill(0)
	for event in records:
		var route=Run.MAPS.find(event.get_slice(" · ",0))
		if route<0: continue
		var row=records[event]
		counts[route]=maxi(counts[route],int(row.get("pickups",{}).get("value",0)))
		if route==5:
			counts[Art.STAR]=maxi(counts[Art.STAR],int(row.get("stars",{}).get("value",0)))
		if " · Free · " not in event and row.has("time") and row.time.value>0: counts[Art.CUP]=1
	# Old profiles kept only the latest race and the aggregate finish count.
	if book.get("finishes",0)>0: counts[Art.CUP]=1
	var last=book.get("last",{})
	if last.get("place",0) and (last.get("items") is float or last.get("items") is int):
		var route=int(last.route)
		counts[route]=maxi(counts[route],clampi(int(last.items),0,50))
	for map in book.get("cards",{}):
		var route=Run.MAPS.find(map)
		if route>=0:
			counts[route]=maxi(counts[route],book.cards[map])
			counts[Art.CUP]=1
	return counts

static func image(ui,id,x,y,size):
	var p=TextureRect.new()
	p.texture=Art.artwork(id)
	p.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	p.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return ui.place(p,x,y,size,size)

static func face(ui,id,x,y,w,h,earned):
	var f=ColorRect.new()
	f.mouse_filter=Control.MOUSE_FILTER_IGNORE
	f.material=ShaderMaterial.new()
	f.material.shader=FOIL
	f.material.set_shader_parameter("tint",Color(TINT[id]))
	f.material.set_shader_parameter("earned",earned)
	return ui.place(f,x,y,w,h)

static func shine(f):
	var t=f.create_tween()
	t.tween_method(func(v): f.material.set_shader_parameter("sheen",v),-.28,1.74,.68)

static func card(ui,id,x,y,w,h,count):
	var f=face(ui,id,x,y,w,h,count>0)
	var tint=Color(TINT[id])
	var s=w/222.
	var number=SERIES.find(id)+1
	ui.text("%02d"%number,x+16*s,y+8*s,54*s,27*s,roundi(16*s),tint,0)
	var status="Earned" if id==Art.CUP else "Best  ×%d"%count
	ui.text(status if count else "To find",x+57*s,y+8*s,149*s,27*s,roundi(15*s),UI.WHITE if count else "#b3bfd0",2).add_theme_font_override("font",ui.control_font)
	var size=149*s if id not in [0,6,7] else 181*s
	var centre=Vector2(x+w*.5,y+h*.41)
	image(ui,id,centre.x-size*.5,centre.y-size*.5,size)
	ui.text(title(id),x,y+h*.718,w,h*.128,roundi(24*s),UI.WHITE)
	ui.text(origin(id),x,y+h*.844,w,h*.099,roundi(17*s),tint.lightened(.18)).add_theme_font_override("font",ui.control_font)
	return f

static func gallery(game):
	var ui=game.ui
	game.screen("collection",game.records)
	ui.panel(0,0,1280,720,"#050911ed",0)
	ui.heading("My collection",game.records)
	var counts=bests(game.data.records,game.data.get("competition",{}))
	ui.text(game.data.player,645,30,380,53,24,"#dbe5f8",2)
	ui.text("%d / %d"%[counts.size()-counts.count(0),counts.size()],1045,28,190,57,34,"#ffcb61",2)
	for i in SERIES.size():
		var id=SERIES[i]
		var x=45+i%5*242
		var y=112+floori(i/5.)*289
		var f=card(ui,id,x,y,222,269,counts[id])
		var button=ui.button("",x,y,222,269,detail.bind(game,i),UI.NAVY)
		button.tooltip_text=title(id)+" • "+origin(id)
		button.name="Collectible%d"%id
		for state in ["normal","hover","pressed","hover_pressed","focus"]:
			var skin=button.get_theme_stylebox(state)
			skin.bg_color=Color("#ffffff0b" if state=="hover" else "#ffffff22" if state in ["pressed","hover_pressed"] else "#00000000")
			skin.border_color=Color.WHITE if state in ["focus","hover"] else Color.TRANSPARENT
		if not game.opts.reduced:
			button.mouse_entered.connect(shine.bind(f))
			button.focus_entered.connect(shine.bind(f))
		if i==0: ui.focus_first=button

static func detail(game,index):
	var ui=game.ui
	var id=SERIES[index]
	game.screen("collectible",gallery.bind(game))
	ui.panel(0,0,1280,720,"#050911ed",0)
	ui.heading("My collection",gallery.bind(game))
	var count=bests(game.data.records,game.data.get("competition",{}))[id]
	var f=card(ui,id,132,121,448,544,count)
	if not game.opts.reduced: shine(f)
	var how="Find the %s on\n%s."%[title(id).to_lower(),origin(id)]
	if id==Art.CUP: how="Finish a Solo Race or a race\nagainst the computer."
	if id==Art.STAR: how="Find the gold stars along\nthe World Tour roads."
	if id==5: how="Drive through a globe\nin World Tour."
	ui.text("CARD  %02d   /   %02d"%[index+1,SERIES.size()],670,176,510,43,21,Color(TINT[id]),0)
	ui.text(title(id),667,220,550,82,51,UI.WHITE,0)
	ui.text(how,670,314,557,95,29,"#d7e2ef",0).add_theme_font_override("font",ui.control_font)
	var points="Best in one drive   ×%d"%count if count else "%d points each"%Run.Pickups.VALUE
	if id==Art.CUP: points="Trophy earned" if count else "Race mode"
	ui.text(points,670,432,550,50,25,Color(TINT[id]),0)
	ui.button("Previous",670,534,224,73,detail.bind(game,posmod(index-1,SERIES.size())),UI.NAVY,"left",21)
	ui.focus_first=ui.button("Next",915,534,224,73,detail.bind(game,(index+1)%SERIES.size()),UI.GREEN,"right",21)
