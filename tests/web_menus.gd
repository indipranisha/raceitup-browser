extends SceneTree

var game
var failures=0

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func button(label):
	for child in game.ui.get_children():
		if child is Button and child.text==label and not child.is_queued_for_deletion(): return child

func _initialize(): test.call_deferred()

func wait_for_page(page):
	# Headless Godot has no rendered frames. Allow the normal browser loading
	# sequence to advance without skipping the world or vehicle construction.
	for frame in 160:
		if game.page==page: return true
		await process_frame
		RenderingServer.frame_post_draw.emit()
	check(false,"expected "+page+", still on "+game.page)
	return false

func test():
	game=preload("res://src/main.gd").new()
	# This engine instance has an isolated memory filesystem, without IndexedDB.
	game.profile=game.Profile.new("user://test-web-menus.json")
	var assets=game.web_assets
	root.add_child(game)
	game.introduction=true
	game.home()
	check(game.page=="players" and game.world.car.model==0,"first visit before fleet")
	for child in game.ui.get_children():
		if child is LineEdit:
			child.text_submitted.emit("Web QA")
			break
	check(game.page=="home" and game.data.player=="Web QA","choose a driver while loading")
	game.opts.mute=true
	game.garage.open()
	game.garage.load_slot(7)
	game.garage.commit()
	check(game.Profile.new(game.profile.file).data.slot==7,"save a car before preview")
	check(game.page=="home" and not game.world.car,"saved car on Home")
	game.settings()
	check(game.page=="settings","settings during download")
	for child in game.ui.get_children():
		if child is OptionButton and child.is_visible_in_tree() and child.get_item_text(0)=="90 km/h":
			check(child.item_count==3 and child.get_item_text(1)=="120 km/h" and child.get_item_text(2)=="150 km/h","three random speeds")
			child.select(2)
			child.item_selected.emit(2)
			break
	game.settings_back()
	check(game.Profile.new(game.profile.file).data.options.random_speed==150,"random speed saved while loading")
	game.drive_menu()
	game.choose_mode(true)
	game.pick_level(2)
	game.pick_map(3)
	check(game.page=="maps" and game.route==3 and game.tier==2,"maps while both packs pending")
	game.drive_menu()
	game.race_menu.open(game)
	game.race_menu.change_car(6,game)
	game.race_menu.difficulty(2,game)
	check(game.page=="computer" and game.race_menu.slot==6 and game.race_menu.skill==2,"race setup")
	game.home()
	var garage=game.garage
	garage.open()
	check(game.page=="garage" and not game.world.car,"pending garage")
	garage.load_slot(0)
	check(game.world.car.model==0,"hatchback immediately available")
	garage.update("model",4)
	garage.update("model",8)
	garage.switch(1)
	garage.paint("#abcdef")
	check(not game.world.car and game.page=="garage","no wrong preview")
	assets.downloads.fleet=-1
	await process_frame
	await process_frame
	var retry=button("Retry car download")
	check(retry and not retry.disabled,"inline retry")
	if retry: retry.pressed.emit()
	check(assets.downloads.fleet>=0 and game.page=="garage","retry without leaving")
	assets.downloads.fleet=1
	for i in 12: await process_frame
	check(garage.d.body=="#abcdef" and garage.tab==1 and garage.history.size()==3,"edits retained")
	check(game.world.car and game.world.car.model==8 and game.page=="garage","latest preview only")
	check(assets.meshes.size()==8,"fleet cached")
	check(not button("Hold to compare").disabled,"comparison available")
	check(game.data.cars[0].model==0,"draft separate from saved car")
	game.home()
	check(game.world.car.model==7,"saved model restored")
	game.drive_menu()
	game.choose_mode(false)
	game.pick_map(4)
	game.start()
	check(game.page=="download" and game.run==null and game.route==4,"race waits for tracks")
	assets.downloads.tracks=-1
	for i in 2: await process_frame
	var retry_tracks=button("Try again")
	check(retry_tracks and game.run==null,"course failure before launch")
	if retry_tracks: retry_tracks.pressed.emit()
	check(assets.downloads.tracks==0 and game.route==4,"retry keeps route")
	assets.downloads.tracks=1
	if await wait_for_page("race"):
		check(game.run.model==7 and game.run.route==4 and game.world.car.model==7,"resumed selected drive")
		check(game.run.elapsed==0 and game.run.start>0,"no driving before countdown")
		var finger=InputEventScreenTouch.new()
		finger.index=0
		finger.pressed=true
		finger.position=game.pads.forward.get_global_rect().get_center()
		game._input(finger)
		check(game.down("forward",KEY_W),"touch accelerator")
		finger.index=1
		finger.position=game.pads.left.get_global_rect().get_center()
		game._input(finger)
		check(game.down("left",KEY_A),"multi-touch steering")
		finger.canceled=true
		game._input(finger)
		check(not game.down("left",KEY_A) and game.down("forward",KEY_W),"cancel steering independently")
		finger.index=0
		game._input(finger)
		check(not game.down("forward",KEY_W),"cancel throttle")
		game.home()
		game.random_roam()
		check(game.page=="shuffle" and game.shuffle.previews.size()==9,"all random car previews")
		RenderingServer.frame_post_draw.emit()
		game.shuffle.elapsed=game.shuffle.END
		game.shuffle.animate()
		if await wait_for_page("race"):
			check(game.run.random_drive and game.run.level==2,"shuffle launches with saved speed")
		game.home()
		game.drive_menu()
		game.race_menu.open(game)
		game.race_menu.change_car(8,game)
		game.start_computer()
		if await wait_for_page("grid_intro"):
			check(game.field.cars.size()==4 and game.run.model==8 and game.field.ticks==0,"four-car lineup")
			game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			check(game.page=="pause" and game.run.start>0 and not game.grid_intro,"interrupted arrival pauses before countdown")
			game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			game.resume()
			check(game.page=="race" and game.run.start>0,"resume to countdown")
	print("WEB MENU TEST failures=",failures)
	quit(failures)
