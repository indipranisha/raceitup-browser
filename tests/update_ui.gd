extends SceneTree
# Run only on a disposable packaged installation inside an isolated QA home.
# --live exercises the real public release, including install and relaunch.
func _initialize(): test.call_deferred()

func snap(name):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://"+name+".png")

func test():
	var home=OS.get_environment("RACEITUP_QA_HOME")
	if OS.has_feature("editor") or "qa-home" not in home or not OS.get_executable_path().begins_with(home+"/") or not OS.get_user_data_dir().begins_with(home+"/"):
		quit(2)
		return
	var previous=load("res://src/profile.gd").new("user://profile.json")
	if previous.data.has("player"): previous.data.player="Update QA"
	previous.data.slot=2
	previous.data.cars[2].name="MIGRATED"
	previous.data.options.music=12
	previous.data.options.mute=true
	previous.data.stamps=[1,2]
	previous.data.records={"sample":{"time":{"value":222,"car":"Pickup","hits":0,"metres":143,"date":"test"}}}
	previous.save()
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	var u=game.updates.service
	var live="--live" in OS.get_cmdline_user_args()
	print("Profile ",game.profile.file)
	if game.data.cars[2].name!="MIGRATED" or not game.profile.file.begins_with(home+"/RaceItUp/Data/") or not game.profile.save():
		printerr("Migration failed")
		quit(1)
		return
	await snap("before")
	if not live:
		u.http.cancel_request()
		u.offer=u.verified(FileAccess.get_file_as_bytes(home+"/RaceItUp-update.json"),OS.get_name())
		u.transition("available","Version "+u.offer.version+" is ready.")
	var end=Time.get_ticks_msec()+35000
	while u.state=="checking" and Time.get_ticks_msec()<end: await process_frame
	print("Offer ",u.state," ",u.message)
	if not u.offer or not game.updates.dot.visible:
		quit(1)
		return
	await snap("green")
	game.updates.open()
	await snap("confirm")
	game.updates.leave()
	if game.page!="home" or not game.updates.dot.visible:
		quit(1)
		return
	game.updates.open()
	if live:
		u.confirm(game.profile)
	else:
		DirAccess.make_dir_recursive_absolute(u.folder)
		u.download=u.folder.path_join(u.offer.name)
		DirAccess.copy_absolute(home+"/"+u.offer.name,u.download)
		if not u.matches(u.download,u.offer):
			quit(1)
			return
		u.install()
	while u.state in ["downloading","installing"]: await process_frame
	print("Installer ",u.state," ",u.message)
	if u.state!="restarting": quit(1)
