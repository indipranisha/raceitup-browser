extends SceneTree
# Run the updater bundled in the previous release, using a disposable install.
func _initialize():
	upgrade.call_deferred()

func upgrade():
	var folder=load("res://src/install_paths.gd").data_dir()
	var allow=OS.get_environment("RACEITUP_TEST_DATA").replace("\\","/")
	if OS.has_feature("editor") or folder.to_lower()!=allow.to_lower() or OS.get_environment("RUNNER_ENVIRONMENT")!="github-hosted":
		quit(2)
		return
	var profile=load("res://src/profile.gd").new()
	var client=load("res://src/updater.gd").new()
	root.add_child(client)
	var target=OS.get_environment("CANDIDATE")
	if client.current!=OS.get_environment("PREVIOUS") or not client.newer(target,client.current):
		quit(3)
		return
	var path=OS.get_environment("STAGED_UPDATE").replace("\\","/")
	if path.is_empty():
		client.start()
		while client.state=="checking": await process_frame
	else:
		# Exercise the installed client's signature checks and actual download.
		client.running=true
		client.set_process(true)
		client.transition("checking")
		var feed=FileAccess.get_file_as_bytes(path.path_join("RaceItUp-update.json"))
		client.received(HTTPRequest.RESULT_SUCCESS,200,[],feed)
	if client.state!="available" or client.offer.get("version")!=target:
		printerr(client.state," ",client.message)
		quit(4)
		return
	client.confirm(profile)
	while client.state in ["downloading","installing"]: await process_frame
	print("Updater ",client.current," -> ",target," ",client.state," ",client.message)
	quit(0 if client.state=="restarting" else 7)
