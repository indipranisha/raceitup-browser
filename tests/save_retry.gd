extends SceneTree
# Force a real write error without touching the player's save or relying on permissions.
const Profile=preload("res://src/profile.gd")
var game
var failures=0

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func press(label):
	for item in game.ui.get_children():
		if item is Button and item.text==label:
			item.pressed.emit()
			return
	check(false,"missing "+label)

func _initialize(): exercise.call_deferred()

func exercise():
	var folder="user://save-retry-%d"%Time.get_ticks_usec()
	DirAccess.make_dir_absolute(folder)
	var path=folder.path_join("profile.json")
	var tmp=path+".tmp"
	game=load("res://main.tscn").instantiate()
	game.profile=Profile.new(path)
	game.profile.data.options.mute=true
	check(game.profile.switch_player("Ari"),"initial profile")
	root.add_child(game)
	game.smoke=true
	game.set_physics_process(false)
	game.set_process(false)
	game.mode=false
	game.route=0
	game.start()
	var race=game.run
	race.active=3500
	race.elapsed=3500
	race.distance=race.finish_m
	race.path=race.finish_m
	race.finished=true
	DirAccess.make_dir_absolute(tmp)
	game.results()
	check(game.page=="save_failed" and game.run==race,"hold results until saved")
	check(Profile.new(path).data.records.is_empty(),"previous save intact")
	var records=game.data.records.duplicate(true)
	press("Try again")
	check(game.page=="save_failed" and game.data.records==records,"repeated failure keeps records")
	DirAccess.remove_absolute(tmp)
	press("Try again")
	check(game.page=="results" and not game.profile.warning,"results after retry")
	var saved=Profile.new(path)
	check(saved.data.player=="Ari" and saved.data.stamps==[0] and saved.data.records.size()==1,"single stamp after restart")
	check(game.data.records==records,"original personal best preserved")
	game.mode=true
	game.start()
	game.run.active=120
	game.run.path=80.
	game.run.elapsed=120
	DirAccess.make_dir_absolute(tmp)
	game.leave(game.home)
	check(game.page=="save_failed" and game.run!=null,"hold Free Roam exit")
	press("Continue unsaved")
	check(game.page=="home" and game.profile.warning and game.data.records.size()==2,"retain temporary progress")
	game.settings()
	game.opts.mirror=false
	game.settings_back()
	check(game.page=="save_failed","settings failure visible")
	DirAccess.remove_absolute(tmp)
	press("Try again")
	saved=Profile.new(path)
	check(not saved.data.options.mirror and saved.data.records.size()==2 and saved.data.stamps==[0],"later save includes pending roam")
	DirAccess.make_dir_absolute(tmp)
	game.shutdown()
	check(game.page=="save_failed","close failure requires explicit choice")
	DirAccess.remove_absolute(tmp)
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
	DirAccess.remove_absolute(folder)
	print("Save retry failures ",failures)
	if failures: quit(1)
	else: game.finish_shutdown()
