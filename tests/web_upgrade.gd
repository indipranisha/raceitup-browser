extends SceneTree
# Run in a separate instance of the exported engine for each phase.
const Profile = preload("res://src/profile.gd")
const SAVE = "user://upgrade-fixture.json"
var failures = 0

func check(ok, label):
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func _initialize():
	exercise.call_deferred()

func exercise():
	var phase = FileAccess.get_file_as_string("/phase")
	var version = ProjectSettings.get_setting("application/config/version")
	var previous = FileAccess.get_file_as_string("/previous-version")
	check(version == (previous if phase == "seed" else FileAccess.get_file_as_string("/target-version")), "unexpected export " + str(version))
	if phase == "seed":
		var old = Profile.new(SAVE)
		old.data.options.mute = true
		old.data.options.view = 4
		old.data.options.length_m = 1000
		old.data.slot = 8
		old.data.cars[8].body = "#0a1020"
		old.data.cars[8].vinyl = old.data.cars[0].vinyl.duplicate(true)
		old.data.cars[8].vinyl["Left front door"][0].symbol = "42"
		check(old.switch_player("First"), "first driver")
		old.data.unlocked = 4
		old.data.stamps = [2, 4]
		old.data.records = {"Solo": {"time": {"value": 45, "metres": 1000, "hits": 0, "date": "2026-12-28", "car": "Hatchback"}}}
		check(old.switch_player("Second"), "second driver")
		old.data.stamps = [0]
		if previous == "0.9.8":
			check(not old.data.options.has("random_speed"), "legacy defaults")
		else:
			old.data.options.random_speed = 120
		check(old.save(), "original save")
	else:
		var file = FileAccess.open(SAVE, FileAccess.WRITE)
		file.store_buffer(FileAccess.get_file_as_bytes("/previous.json"))
		file.close()
		var profile = Profile.new(SAVE)
		var data = profile.data
		check(profile.warning.is_empty() and not profile.read_only, "profile loaded")
		check(data.player == "Second" and data.stamps == [0] and profile.open_level() == 0, "active driver")
		check(data.slot == 8 and data.cars[8].body == "#0a1020", "custom car")
		check(data.cars[8].vinyl["Left front door"][0].symbol == "42", "vinyl")
		check(data.options.view == 4 and data.options.mute, "settings")
		check(data.others.First.stamps == [2, 4] and data.others.First.records.Solo.time.value == 45, "solo records")
		if phase == "race":
			check(data.options.random_speed == (90 if previous == "0.9.8" else 120), "migrated speed")
			await race(profile)
		else:
			check(data.options.random_speed == 150, "saved speed")
			check(data.competition.finishes == 1 and data.competition.starts == 1 and data.competition.bests.size() == 1, "one completed race")
			check(data.competition.last.tier == 2 and data.competition.last.route == 6, "race choices")
			check(profile.switch_player("First") and profile.open_level() == 4, "old unlocks")
			check(not data.competition, "separate scores")
			check(profile.switch_player("Second") and data.competition.finishes == 1, "restored driver")
	if failures == 0:
		if phase != "reload": print("PROFILE ", FileAccess.get_file_as_string(SAVE))
		print("UPGRADE PASS ", phase)
	quit(int(failures > 0))

func race(profile):
	var game = load("res://main.tscn").instantiate()
	game.profile = profile
	root.add_child(game)
	game.smoke = true
	game.set_physics_process(false)
	game.settings()
	for item in game.ui.get_children():
		if item is OptionButton and item.get_item_text(0) == "90 km/h":
			item.select(2)
			item.item_selected.emit(2)
			break
	game.settings_back()
	check(game.opts.random_speed == 150, "speed choice")
	game.drive_menu()
	game.race_menu.open(game)
	game.race_menu.seed_value = 12
	game.race_menu.choose(6, game)
	game.tier = 2
	game.start_computer()
	for frame in 160:
		if game.page == "grid_intro": break
		await process_frame
		RenderingServer.frame_post_draw.emit()
	check(game.page == "grid_intro" and game.field.cars.size() == 4, "four cars on grid")
	if game.page != "grid_intro": return
	game.end_intro()
	game.send_key(KEY_W, true)
	Input.flush_buffered_events()
	for tick in 6000:
		if game.page != "race": break
		game._physics_process(1.0/60)
	game.send_key(KEY_W, false)
	Input.flush_buffered_events()
	check(game.page == "computer_results", "race completed")
