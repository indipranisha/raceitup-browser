extends SceneTree
func _initialize():
	check_start.call_deferred()
func check_start():
	print("Smoke path ",OS.get_user_data_dir())
	if not OS.has_environment("RACEITUP_QA_HOME") or not OS.get_user_data_dir().begins_with(OS.get_environment("RACEITUP_QA_HOME")+"/") or "qa-home" not in OS.get_user_data_dir():
		quit(2)
		return
	var game=load("res://main.tscn").instantiate()
	game.profile=load("res://src/profile.gd").new("user://qa-profile.json")
	root.add_child(game)
	await create_timer(0.6).timeout
	game.settings()
	for button in game.ui.get_children():
		if button is Button and button.text=="About":
			button.pressed.emit()
			break
	var links=["https://raceitup.prateekdubey.in","Developer website","GitHub"]
	var version_visible=false
	for item in game.ui.get_children():
		if item is RichTextLabel:
			printerr("Unexpected scrolling text on About")
			quit(1)
			return
		if item is Label and item.text=="Version "+str(ProjectSettings.get_setting("application/config/version")):
			version_visible=item.is_visible_in_tree()
		if item is Button and item.is_visible_in_tree() and not item.disabled and item.pressed.has_connections():
			links.erase(item.text)
	if game.page!="about" or not links.is_empty() or not version_visible:
		printerr("About screen is incomplete")
		quit(1)
		return
	game.back.call()
	if game.page!="settings":
		quit(1)
		return
	print("About screen version, three links and Back verified")
	game.home()
	game.opts.view=0
	game.drive_menu()
	game.start()
	game.run.start=0
	game.run.world=7000
	game.send_key(KEY_W,true)
	await create_timer(2.25).timeout
	print("0.8.2 driving at ",game.run.speed," km/h")
	game.send_key(KEY_SHIFT,true)
	await create_timer(0.3).timeout
	print("Shift+W speed ", game.run.speed, " km/h ")
	var ok=game.run.boost and game.run.speed>53 and game.run.speed<70
	await create_timer(1.35).timeout
	ok=ok and is_equal_approx(game.run.speed,91.875) and game.run.finish_m==2000
	ok=ok and game.hud.time.text.ends_with("/ 2.00 km")
	game.send_key(KEY_V,true)
	await create_timer(0.25).timeout
	print("Cockpit ", game.world.cockpit.visible)
	if not ok or not game.world.cockpit.visible:
		quit(1)
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://road.png")
	game.shutdown()
