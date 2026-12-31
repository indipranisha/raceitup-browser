extends RefCounted
const UI=preload("ui.gd")
const Field=preload("competition.gd")
const Run=Field.Run
const Car=preload("car.gd")
const DAY=["Automatic","Day","Night"]
const INK="#0b111df5"
const SOFT="#b9cee6"
const GOLD="#ffe34b"
var skill=0
var day=0
var length_m=2000
var seed_value=0
var clock=0
var slot=0
var rows=[]
var labels=[]
var old_order=""
var cup_button

static func driver_name(id):
	return "#%d  %s"%[id,Field.NAMES[id]] if id else "You"

func photo(ui,resource,x,y,w,h):
	var image=TextureRect.new()
	image.texture=load("res://assets/"+resource+".jpg")
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.place(image,x,y,w,h)

func card(ui,name,icon,art,x,y,w,h,action,primary=false):
	var button=ui.button("",x,y,w,h,action,UI.GREEN if primary else UI.NAVY)
	button.tooltip_text=name
	photo(ui,art,x+5,y+5,w-10,h-75)
	var badge=TextureRect.new()
	badge.texture=ui.icon(icon)
	badge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	badge.modulate=Color(UI.FLARE)
	ui.place(badge,x+23,y+h-54,38,38)
	ui.text(name,x+74,y+h-66,w-83,61,26 if w>450 else 22,UI.GRAPHITE if primary else UI.PAPER,0)
	return button

func drive(g):
	var ui=g.ui
	g.screen("drive",g.home)
	ui.heading("Drive",g.home)
	ui.button("Settings",995,31,236,60,g.settings,UI.NAVY,"gear",22)
	card(ui,"Solo Race","flag","route0",48,124,498,276,g.choose_mode.bind(false))
	ui.focus_first=card(ui,"Race Against Computer","rivals","rivals",562,124,670,276,open.bind(g),true)
	card(ui,"Free Roam","map","route1",48,418,384,246,g.choose_mode.bind(true))
	card(ui,"Random Free Roam","shuffle","route7",448,418,384,246,g.random_roam)
	card(ui,"World Tour","globe","ring",848,418,384,246,g.world_tour)

# Always offer 90, 120 and 150 km/h. Solo Race unlocks the higher levels.
func highest_tier(g):
	return maxi(2,g.profile.open_level())

func open(g):
	var last=g.data.get("competition",{}).get("last",{})
	g.mode=false
	g.random_session=false
	slot=int(g.data.slot)
	skill=int(last.get("difficulty",0))
	length_m=int(last.get("length",g.opts.length_m))
	day=int(last.get("day",0))
	g.route=int(last.get("route",0))
	g.tier=mini(highest_tier(g),int(last.get("tier",g.profile.open_level())))
	seed_value=randi()
	clock=g.data.clock
	setup(g)

func field(g):
	var settings=g.opts.duplicate()
	settings.length_m=length_m
	return Field.new(settings,g.tier,g.route,[clock,9000,22800][day],seed_value,int(g.data.cars[slot].model),skill,day)

func choose(i,g):
	g.route=i
	g.speak(Run.MAPS[i])
	setup(g)

func difficulty(i,g):
	skill=i
	setup(g)

func change_car(i,g):
	slot=i
	var model=int(g.data.cars[i].model)
	if g.web_assets.car_ready(model): g.showroom_sound(model)
	setup(g)

func setup(g):
	var ui=g.ui
	g.screen("computer",g.drive_menu)
	ui.heading("Race Against Computer",g.drive_menu)
	ui.button("Race records",964,30,265,59,history.bind(g),UI.NAVY,"cup",21)
	for j in 8:
		var i=[0,1,2,3,4,6,7,5][j]
		var x=44+j*150
		var active=i==g.route
		var tile=ui.button("",x,117,141,129,choose.bind(i,g),UI.GREEN if active else UI.NAVY)
		tile.tooltip_text=Run.MAPS[i]
		photo(ui,"ring" if i==5 else "route%d"%i,x+4,121,133,78)
		ui.text(Run.MAPS[i],x,202,141,38,16,UI.GRAPHITE if active else UI.PAPER)
		if active: ui.panel(x+4,197,133,4,UI.FLARE,0)
	ui.panel(44,266,650,398,INK,10)
	ui.text("Opponent difficulty",70,280,590,35,21,UI.PAPER,0)
	for i in 3:
		ui.button(Field.LEVELS[i],70+202*i,325,190,53,difficulty.bind(i,g),UI.GOLD if skill==i else UI.NAVY,"",22)
	ui.text(["Follow the items for faster exits","Race for the item line • pass when clear","Master the item line and time Nitrox"][skill],70,385,598,34,17,SOFT,0)
	var models=Car.TYPES.map(func(t): return t.replace("Sedan · ","").replace("SUV · ",""))
	var garage=[]
	for design in g.data.cars:
		var label=models[int(design.model)]
		if label in garage: label+=" · "+(design.name if design.name else design.body)
		garage.append(label)
	ui.select("Your car",garage,slot,70,433,280,change_car.bind(g))
	var levels=[]
	for i in range(highest_tier(g)+1): levels.append("L%d    /    %d km/h"%[i+1,Run.CAPS[i]])
	ui.select("Speed level",levels,g.tier,372,433,292,func(i): g.tier=i; setup(g))
	var tour=g.route==5
	var lengths=Run.LENGTHS.map(func(m): return "%d km"%(m/1000))
	ui.select("Race distance",["1 lap    /    2.64 km"] if tour else lengths,0 if tour else Run.LENGTHS.find(length_m),70,531,280,func(i): length_m=Run.LENGTHS[i]).disabled=tour
	ui.select("Time of day",DAY,day,372,531,292,func(i): day=i)
	var cap=int(g.opts.limit)
	var note="No Nitrox headroom at this limit" if cap<=Run.CAPS[g.tier] else "Release Shift after a burst. Press again to boost."
	ui.text(note,70,615,590,35,16,GOLD if cap<=Run.CAPS[g.tier] else SOFT,0)
	var preview=field(g)
	ui.panel(714,266,521,291,INK,10)
	ui.text("Starting grid",737,279,327,39,24,UI.WHITE,0)
	ui.text("YOU   /   P%d"%preview.rank,1054,280,154,37,17,GOLD,2)
	for n in Field.SIZE:
		var id=preview.grid[n]
		var y=332+n*54
		var color=Field.COLORS[id]
		ui.panel(738,y+6,5,26,color,1)
		ui.text(str(n+1),751,y,30,38,18,SOFT)
		ui.text(driver_name(id),790,y,132,38,20,color,0)
		ui.text(models[preview.cars[id].model],923,y,281,38,18,UI.WHITE,2)
	ui.focus_first=ui.button("Start Race",714,575,521,89,g.start_computer,UI.GREEN,"flag",32)

static func time_text(us):
	var millis=roundi(us/1000.)
	return "%d:%02d.%03d"%[millis/60000,(millis/1000)%60,millis%1000]

func results(g):
	var f=g.field
	var r=g.run
	var info=r.race_result
	var ui=g.ui
	g.run=null
	g.world.mirror.free()
	g.screen("computer_results",g.home)
	g.sound.fx("level" if f.rank==1 else "stamp")
	g.speak("First place!" if f.rank==1 else "Race complete")
	ui.heading("Race complete" if not g.profile.warning else "Race complete • Unsaved",g.home)
	ui.panel(49,129,397,376,INK,10)
	ui.text(Run.MAPS[g.route],72,151,351,44,28,UI.WHITE,0)
	ui.text(Field.LEVELS[skill]+"    /    "+g.km(r.finish_m),72,199,350,35,20,SOFT,0)
	ui.text(("Tied " if info.tie>1 else "")+["1st","2nd","3rd","4th"][f.rank-1],70,236,350,99,64,GOLD,0)
	ui.text(time_text(info.time),72,342,350,45,32,UI.WHITE,0)
	ui.text("%d pts    /    %d collected"%[r.score(),r.pickups.count],72,392,350,36,20,SOFT,0)
	var target=Run.item_target(r.finish_m)
	var medal="Collector medal" if info.items>=target else "%d more for collector"%[target-info.items]
	ui.text(medal,72,431,350,30,19,GOLD,0)
	ui.text("Fastest time!" if info.best else "Fastest   "+time_text(g.data.competition.bests[info.key].time),72,463,350,30,19,"#66f1bd",0)
	ui.panel(467,129,762,376,INK,10)
	ui.text("FINISH ORDER",493,143,318,37,18,SOFT,0)
	ui.text("TIME",837,143,166,37,16,SOFT,2)
	ui.text("GAP",1036,143,165,37,16,SOFT,2)
	rows.clear()
	labels.clear()
	old_order=""
	for n in Field.SIZE:
		var y=194+n*74
		rows.append(ui.panel(488,y,717,55,"#172137",5))
		labels.append([ui.text("",507,y,66,55,22),ui.text("",582,y,217,55,22,UI.WHITE,0),ui.text("",801,y,201,55,21,UI.WHITE,2),ui.text("",1015,y,173,55,18,SOFT,2)])
	refresh(f)
	ui.button("Home",49,552,270,87,g.home,UI.NAVY,"home",24)
	if g.cup_round>=0:
		ui.text("Champion Cup  •  Round %d / 3"%(g.cup_round+1),337,552,419,87,23,GOLD)
		cup_button=ui.button("Standings",774,552,455,87,g.cup_standings,UI.GREEN,"cup",27)
		ui.focus_first=cup_button
		update_cup(f)
		return
	ui.button("New Race",337,552,419,87,new_race.bind(g),UI.NAVY,"flag",26)
	if info.gap>0:
		ui.text(("%.6f s to beat" if info.gap<10000 else "%.3f s to beat")%(info.gap/1000000.),775,508,453,36,20,GOLD)
	ui.focus_first=ui.button("Rematch",774,552,455,87,g.start_computer.bind(true),UI.GREEN,"restart",29)

func update_cup(f):
	cup_button.disabled=not f.cars[f.order.back()].finished
	cup_button.text="Waiting for finishers" if cup_button.disabled else "Standings"

func new_race(g):
	g.field=null
	g.world.garage(g.data.cars[g.data.slot])
	seed_value=randi()
	setup(g)

func refresh(f):
	var key=str(f.order)+str(f.order.filter(func(i): return f.cars[i].finished))
	if key==old_order: return
	old_order=key
	for n in Field.SIZE:
		var id=f.order[n]
		var r=f.cars[id]
		var line=labels[n]
		rows[n].get_theme_stylebox("panel").bg_color=Color("#14446a" if id==0 else "#182236")
		line[0].text=str(f.place(id)) if r.finished else "–"
		line[1].text=driver_name(id)
		line[1].add_theme_color_override("font_color",Color(Field.COLORS[id]))
		line[2].text=time_text(r.finish_us) if r.finished else "Racing"
		if r.finished:
			for other in f.cars:
				if other!=r and other.finished and abs(other.finish_us-r.finish_us)<1000:
					line[2].text=time_text(r.finish_us-r.finish_us%1000)+("%03d"%(r.finish_us%1000))
					break
		var gap=r.finish_us-f.cars[f.order[0]].finish_us
		line[3].text=("Leader" if gap==0 else ("+%.6f" if gap<10000 else "+%.3f")%(gap/1000000.)) if r.finished else ""

func history(g):
	var ui=g.ui
	g.screen("race_records",setup.bind(g))
	ui.heading("Computer race records",setup.bind(g))
	ui.panel(110,148,1060,420,INK,10)
	var book=g.data.get("competition",{})
	ui.text(g.data.player+"    /    All races",155,182,967,53,30,UI.WHITE,0)
	for i in 6:
		var x=121+i*170
		ui.text(["Starts","Finishes","Wins","Shared first","Withdrawals","Podiums"][i],x,265,164,44,21,SOFT)
		ui.text(str(int(book.get(["starts","finishes","wins","shared","withdrawals","podiums"][i],0))),x,307,164,64,39,GOLD)
	var key=field(g).cars[0].race_result.key
	var best=book.get("bests",{}).get(key)
	var bests=book.get("bests",{})
	var previous=bests.get(key.replace("v4/","v3/"))
	var legacy=bests.get(key.replace("v4/","v2/"),bests.get(key.replace("v4/","v1/")))
	ui.text(Run.MAPS[g.route]+"   /   "+Field.LEVELS[skill]+"   /   Level "+str(g.tier+1),150,413,980,47,22)
	if best:
		var fast="Fastest   "+time_text(best.time)
		if best.has("fastest_place"): fast+="  (P%d)"%best.fastest_place
		var rank="Best place   P%d"%best.place
		if best.has("place_time"): rank+="  ("+time_text(best.place_time)+")"
		ui.text(fast+"      •      "+rank,150,457,980,42,22,SOFT)
	else:
		ui.text("Finish with these settings to set a personal best.",150,457,980,42,21,SOFT)
	for i in 2:
		var row=[previous,legacy][i]
		if row:
			ui.text("%s    /    Fastest %s    /    Best place %d"%[["Previous rules","Five-car grid"][i],time_text(row.time),row.place],150,500+i*30,980,29,16,SOFT)
	ui.focus_first=ui.button("Back to setup",426,590,428,77,setup.bind(g),UI.GREEN,"back",24)
