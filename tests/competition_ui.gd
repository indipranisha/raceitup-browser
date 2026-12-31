extends SceneTree
var game
var fails=0
var folder
func _initialize(): test.call_deferred()
func check(ok,label):
	if not ok:
		fails+=1
		printerr("FAIL ",label)
func snap(label):
	game.set_physics_process(false)
	for i in 2:
		await process_frame
		RenderingServer.force_draw()
	root.get_texture().get_image().save_png(folder+"/"+label+".png")
	print(label," ",game.page)
func press(name):
	for node in game.ui.get_children():
		if node.visible and node is Button and (node.text.nocasecmp_to(name)==0 or node.tooltip_text==name):
			node.pressed.emit()
			return
	check(false,"missing "+name)
func test():
	folder=OS.get_environment("RACEITUP_QA_HOME")
	if "qa-home" not in folder or not OS.get_user_data_dir().begins_with(folder+"/"):
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	game.profile=load("res://src/profile.gd").new("user://grid-%d.json"%Time.get_ticks_usec())
	game.profile.data.options.mute=false
	game.profile.data.options.sound=1
	game.profile.data.options.music=0
	game.profile.data.options.length_m=1000
	game.profile.data.player="Race QA"
	game.profile.data.unlocked=4
	# Ignore activation clicks only during the first two menu frames.
	# Restore viewport input for the simulated driving keys below.
	root.gui_disable_input=true
	root.add_child(game)
	game.smoke=true
	game.set_physics_process(false)
	game.drive_menu()
	check(game.page=="drive","drive chooser opened")
	await snap("drive")
	check(game.page=="drive","drive chooser stays open")
	root.gui_disable_input=false
	press("Race Against Computer")
	press("Medium")
	press("Candy Circuit")
	game.race_menu.seed_value=12
	game.race_menu.change_car(5,game)
	await snap("setup")
	press("Start Race")
	await wait_for_launch(game)
	check(game.field and game.world.others.size()==3,"four cars")
	check(game.page=="grid_intro" and game.grid_intro.cars.size()==4,"four-car arrival")
	game.set_process(false)
	var clock=game.field.clock
	for i in 220:
		game._physics_process(1./60)
		game._process(1./60)
	check(game.field.ticks==0 and game.run.start==180 and game.field.clock==clock,"no driving during montage")
	check(game.grid_intro.clouds.any(func(c):return c[0].visible),"tyre smoke")
	await snap("arrival")
	for i in 180:
		if game.page=="grid_intro": game._process(1./60)
	game.set_process(true)
	check(game.page=="race" and not game.grid_intro and game.run.start==180,"intro releases to countdown")
	check(game.world.pickup_view.visible and game.hud.place.text.ends_with("/ 4"),"four-car HUD restored")
	await snap("grid")
	for i in 185: game._physics_process(1./60)
	game.pause()
	var t=game.field.ticks
	game._physics_process(1./60)
	check(t==game.field.ticks,"pause")
	game.resume()
	game.send_key(KEY_W,true)
	for i in 290: game._physics_process(1./60)
	await snap("course")
	check(game.sound.rivals.size()==3,"rival engine voices")
	for view in 5:
		game.drive_view=view
		game.update_hud(0)
		RenderingServer.force_draw()
	for i in 5000:
		if game.page!="race": break
		game._physics_process(1./60)
	check(game.page=="computer_results","finish")
	await snap("finish")
	var grid=game.field.grid.duplicate()
	var book=game.data.competition
	check(book.finishes==1 and book.starts==1 and not game.data.stamps and not game.data.records,"separate result")
	press("Rematch")
	await wait_for_launch(game)
	check(game.page=="race" and game.run.start==180 and not game.grid_intro,"rematch countdown")
	check(game.field.grid==grid and game.run.elapsed==0,"rematch")
	for i in 181: game._physics_process(1./60)
	game.pause()
	game.confirm(game.home)
	press("Leave")
	check(book.withdrawals==1,"withdrawal")
	game.drive_menu()
	press("Race Against Computer")
	press("Race records")
	await snap("record")
	game.back.call()
	press("World Tour")
	game.opts.reduced=true
	press("Start Race")
	await wait_for_launch(game)
	check(game.page=="grid_intro" and game.grid_intro.clouds.is_empty(),"quiet grid on reduced motion")
	game.send_key(KEY_SPACE,true)
	game.send_key(KEY_SPACE,false)
	check(game.page=="race" and game.run.start==180,"keyboard skip")
	for i in 320: game._physics_process(1./60)
	await snap("ring")
	game.send_key(KEY_W,true)
	for i in 8000:
		if game.page!="race": break
		game._physics_process(1./60)
	check(game.page=="computer_results" and game.field.cars[0].gates==10,"outer lap")
	game.home()
	game.drive_menu()
	press("Solo Race")
	check(game.page=="maps" and not game.mode and not game.field,"solo")
	game.drive_menu()
	press("Free Roam")
	check(game.page=="maps" and game.mode,"roam")
	game.sound.shutdown()
	await game.sound.drain()
	print("Computer race UI failures ",fails)
	quit(int(fails>0))

# Browser scenery is constructed over multiple frames before the countdown.
func wait_for_launch(scene):
	for frame in 160:
		if scene.page!="loading": return
		await process_frame
		if DisplayServer.get_name()=="headless": RenderingServer.frame_post_draw.emit()
	check(false,"scenery loading timed out")
