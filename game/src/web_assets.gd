extends RefCounted
# Only the browser build splits the export. Menu actions that need a pending
# pack wait here, before creating a race or advancing any physics.
var downloads
var mounted={}
var meshes=[]

func _init():
	if OS.has_feature("web"):
		downloads=JavaScriptBridge.get_interface("raceitupAssets")

func ready(name):
	if not downloads or mounted.has(name): return true
	if downloads[name]!=1: return false
	if not ProjectSettings.load_resource_pack("/"+name+".pck",false):
		downloads[name]=-1
		return false
	mounted[name]=true
	return true

func car_ready(model):
	return model==0 or ready("fleet")

func warm_fleet(game):
	if not downloads: return
	# The web export is single-threaded. Keep the meshes in Godot's resource
	# cache, spreading their decoding over menu frames. Never delay Play.
	while not ready("fleet"):
		await game.get_tree().process_frame
	for file in preload("vehicle_spec.gd").FILES.slice(1):
		await game.get_tree().process_frame
		if game.run: return
		meshes.append(load("res://assets/vehicles/"+file+".res"))

# The control belongs to this particular menu. Re-selecting a car or leaving
# queues it for deletion, cancelling the old preview even on the same page.
func wait_in_menu(name,control,show_progress=false):
	while not ready(name):
		if show_progress:
			var progress=downloads[name]
			control.disabled=progress>=0
			control.text="Loading cars… %d%%"%int(progress*100) if progress>=0 else "Retry car download"
		await control.get_tree().process_frame
		if not is_instance_valid(control) or control.is_queued_for_deletion(): return false
	return true

func car_progress(game,x):
	var button=game.ui.button("",x-166,326,332,62,func(): downloads.retry("fleet"),game.NAVY,"",21)
	if not await wait_in_menu("fleet",button,true): return false
	button.queue_free()
	return true

func pending(game, names, action:Callable):
	for name in names:
		if ready(name): continue
		wait_for(game,names,action)
		return true
	return false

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
		if not ready(name):
			label.text="Download interrupted"
			ui.focus_first=ui.button("Try again",438,474,404,85,func():
				downloads.retry(name)
				wait_for(game,names,action)
			,game.GREEN)
			return
	action.call()
