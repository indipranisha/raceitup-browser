extends RefCounted
const UI=preload("ui.gd")
var group=0
var metric=0
var offset=0

func choose(game):
	var ui=game.ui
	var profile=game.profile
	var first=profile.data.player.is_empty()
	var driving=game.run!=null
	if driving: game.world.mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var cancel=game.resume if driving else game.home
	game.screen("players",Callable() if first else cancel)
	ui.panel(0,0,1280,720,"#07172888",0)
	ui.panel(296,92,688,536,"#102c50f8",34,2)
	if not first: ui.button("",322,117,65,60,cancel,UI.BLUE,"back")
	ui.text("Who’s driving?",388,114,504,66,41)
	ui.text("Enter a nickname to save your scores." if first else ("Switching restarts the drive for the new player." if driving else "Choose your name or add a new driver."),315,180,650,46,21,"#a9deff")
	var field=LineEdit.new()
	field.max_length=18
	field.placeholder_text="Your name"
	field.alignment=HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_override("font",UI.BODY)
	field.add_theme_font_size_override("font_size",31)
	field.add_theme_stylebox_override("normal",ui.skin("#214b77",14))
	ui.place(field,365,251,550,73)
	var names=profile.players()
	var error=ui.text("",319,525,642,58,19,"#ffd56a")
	var apply=func(raw):
		if not raw.strip_edges():
			error.text="Type a name to continue."
			return
		var same=raw.strip_edges().nocasecmp_to(profile.data.player)==0
		if same:
			cancel.call()
			return
		if first and profile.read_only:
			profile.data.player=raw.strip_edges()
			game.home()
			return
		if driving and game.run.roam: profile.record(game.run)
		if not profile.switch_player(raw):
			error.text="Could not save this name. Check the save folder."
			return
		game.select_recent()
		if driving:
			if not game.mode and game.tier>profile.open_level():
				game.run=null
				game.world.mirror.free()
				game.world.garage(game.data.cars[game.data.slot])
				game.drive_menu()
			else: game.start()
		else: game.home()
	field.text_submitted.connect(apply)
	ui.focus_first=ui.button("Let’s drive" if first else "Save & play",365,350,550,74,func(): apply.call(field.text),UI.GREEN,"drive",28)
	if names:
		var menu=ui.select("Saved players",names,names.find(profile.data.player),365,442,369,func(_i): pass)
		ui.button("Select",752,471,163,45,func(): apply.call(names[menu.selected]),UI.TEAL,"",20)
	else:
		ui.text("Read-only folder. Play without saving." if profile.read_only else "Names and scores stay in this browser.",333,448,614,52,19,"#a9deff")
	if not field.has_meta("web_input"): field.grab_focus()

func global_board(game):
	var ui=game.ui
	var profile=game.profile
	game.screen("global",game.home)
	ui.heading("Leaderboard",game.home)
	ui.button("Personal",747,36,219,55,game.records,UI.BLUE,"",22)
	ui.button("Global",979,36,220,55,global_board.bind(game),UI.GREEN,"",22)
	var names=profile.players()
	var groups=[]
	for name in names:
		for key in profile.scores(name):
			if key not in groups: groups.append(key)
	groups.sort()
	ui.panel(82,126,1116,514,UI.NAVY)
	if not groups:
		ui.text("Finish a race to start the leaderboard!",101,270,1078,94,35)
		ui.button("Drive",471,410,338,80,game.drive_menu,UI.GREEN,"drive",30)
		return
	group=clampi(group,0,groups.size()-1)
	var id=groups[group]
	var free=" · Free · " in id
	var keys=["score" if free else "time","peak","passes","average","clean","hits","split","nitro","metres"]
	var labels=["Points" if free else "Finish time","Top speed","Near misses","Average speed","Clean distance","Fewest bumps","First 500 m","Boost time","Distance"]
	if not free:
		keys.append("score")
		labels.append("Points")
	keys.append("pickups")
	labels.append("Collected")
	metric=clampi(metric,0,keys.size()-1)
	ui.select("Drive",groups,group,121,145,709,func(i): group=i; offset=0; global_board(game))
	ui.select("Rank by",labels,metric,851,145,309,func(i): metric=i; offset=0; global_board(game))
	var key=keys[metric]
	var rows=[]
	for name in names:
		var best=profile.scores(name).get(id,{}).get(key)
		if best: rows.append([name,best])
	rows.sort_custom(func(a,b):
		if a[1].value==b[1].value:
			if a[1].hits==b[1].hits: return a[0].naturalnocasecmp_to(b[0])<0
			return a[1].hits<b[1].hits
		return a[1].value<b[1].value if key in ["time","split","hits"] else a[1].value>b[1].value)
	for item in [["Rank",120,92],["Driver",236,312],["Car",565,292],["Best",914,218]]:
		ui.text(item[0],item[1],232,item[2],40,19,"#a9deff",0)
	if offset>=rows.size(): offset=0
	for i in range(offset,mini(offset+5,rows.size())):
		var y=277+(i-offset)*57
		var name=rows[i][0]
		var best=rows[i][1]
		var value=best.value
		var shown=game.precise_clock(value) if key in ["time","split","nitro"] else game.km(value) if key in ["clean","metres"] else "%.1f km/h"%value if key in ["peak","average"] else str(int(value))
		ui.panel(109,y,1062,51,"#136958" if name==profile.data.player else "#204469",11)
		ui.text(str(i+1),123,y,85,51,24,UI.GOLD,0)
		ui.text(name,236,y,314,51,22,UI.WHITE,0,false)
		ui.text(best.car,565,y,338,51,20,UI.WHITE,0)
		ui.text(shown,914,y,249,51,23,UI.WHITE,0)
	if not rows: ui.text("No scores for this event yet.",143,335,994,64,29)
	ui.text("All players on this computer",285,566,710,51,20,"#b8e1ff")
	if offset>0: ui.button("",122,567,93,45,func(): offset-=5; global_board(game),UI.BLUE,"back")
	if offset+5<rows.size(): ui.button("",1063,567,93,45,func(): offset+=5; global_board(game),UI.BLUE,"next")
