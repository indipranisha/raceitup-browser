extends SceneTree
const Profile=preload("res://src/profile.gd")
var failures=0

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _initialize(): exercise.call_deferred()

func speed_menu(game):
	for item in game.ui.get_children():
		if item is OptionButton and item.is_visible_in_tree() and item.get_item_text(0).ends_with("90 km/h"):
			return item
	return null

func exercise():
	var game=load("res://main.tscn").instantiate()
	game.profile=Profile.new("user://speed-test-%d.json"%Time.get_ticks_usec())
	game.profile.data.options.mute=true
	root.add_child(game)
	game.smoke=true
	game.set_physics_process(false)
	var speeds=[90,120,150,180,210]
	for unlocked in 5:
		game.data.unlocked=unlocked
		game.data.erase("competition")
		game.drive_menu()
		game.race_menu.open(game)
		var menu=speed_menu(game)
		var count=[3,3,3,4,5][unlocked]
		if not menu or menu.item_count!=count:
			check(false,"speed choices for Solo level %d"%(unlocked+1))
			continue
		check(menu.selected==unlocked,"default speed follows progress")
		for i in count:
			menu=speed_menu(game)
			check(menu.get_item_text(i).ends_with("%d km/h"%speeds[i]),"speed label")
			menu.item_selected.emit(i)
			var field=game.race_menu.field(game)
			check(field.cars.all(func(car): return car.level==i),"same speed for all drivers")
		game.profile.begin_competition(game.race_menu.field(game).cars[0])
		game.drive_menu()
		game.race_menu.open(game)
		check(speed_menu(game).selected==count-1,"last speed restored")
		game.choose_mode(false)
		check(game.tier==unlocked and game.profile.open_level()==unlocked,"Solo progression unchanged")
		game.home()
		await process_frame
	print("Computer speed failures=",failures)
	quit(failures)
