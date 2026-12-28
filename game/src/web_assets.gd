extends RefCounted
# Only the browser build splits the export. Menu actions that need a pending
# pack wait here, before creating a race or advancing any physics.
var downloads
var mounted={}

func _init():
	if OS.has_feature("web"):
		downloads=JavaScriptBridge.get_interface("raceitupAssets")

func pending(game, names, action:Callable):
	if not downloads: return false
	for name in names:
		if mounted.has(name): continue
		if downloads[name]==1 and mount(name): continue
		wait_for(game,names,action)
		return true
	return false

func mount(name):
	if not ProjectSettings.load_resource_pack("/"+name+".pck",false): return false
	mounted[name]=true
	return true

func wait_for(game,names,action):
	game.screen("download")
	var ui=game.ui
	ui.panel(0,0,1280,720,"#081b30",0)
	var label=ui.text("",100,255,1080,85,38)
	ui.panel(360,395,560,14,game.NAVY,7)
	var bar=ui.panel(360,395,1,14,"#41e4bb",7)
	for name in names:
		if mounted.has(name): continue
		label.text="Loading cars…" if name=="fleet" else "Loading courses…"
		while downloads[name]>=0 and downloads[name]<1:
			bar.size.x=560*downloads[name]
			await game.get_tree().process_frame
		if downloads[name]<0 or not mount(name):
			label.text="Download interrupted"
			ui.focus_first=ui.button("Try again",438,474,404,85,func():
				downloads.retry(name)
				wait_for(game,names,action)
			,game.GREEN)
			return
	action.call()
