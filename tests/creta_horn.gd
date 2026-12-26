extends SceneTree
# Exercise the garage and keyboard paths against a disposable native FMOD installation.
var game
var failures=0

func _initialize(): exercise.call_deferred()

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func playing_creta():
	for voice in game.sound.get_children():
		if voice.stream==game.sound.bank["creta"] and voice.playing and voice.channel.is_playing():
			return true
	return false

func exercise():
	var home=OS.get_environment("RACEITUP_QA_HOME")
	if OS.has_feature("editor") or not "qa-home" in home or not OS.get_executable_path().begins_with(home+"/") or not OS.get_user_data_dir().begins_with(home+"/"):
		quit(2)
		return
	var profile=load("res://src/profile.gd")
	var path="user://horn-qa.json"
	game=load("res://main.tscn").instantiate()
	game.profile=profile.new(path)
	root.add_child(game)
	game.smoke=true
	game.opts.mute=false
	game.data.player="Demo"
	game.data.slot=8
	game.data.cars[8].horn=4
	game.home()
	game.garage.open()
	await process_frame
	check(game.garage.d.horn==4,"keep saved Coach selection until edited")
	var selected=false
	for menu in game.find_children("*","OptionButton",true,false):
		if menu.text=="Coach" and menu.get_item_text(3)=="Creta Signature":
			menu.item_selected.emit(3)
			selected=true
			break
	check(selected and game.garage.d.horn==3,"select Creta Signature")
	await create_timer(1.4).timeout
	check(not playing_creta(),"selection preview ended")
	for button in game.find_children("*","Button",true,false):
		if button.text=="Test" and button.is_visible_in_tree():
			button.pressed.emit()
			break
	await create_timer(.08).timeout
	check(playing_creta(),"garage Test plays Creta horn")
	game.garage.commit()
	check(profile.new(path).data.cars[8].horn==3,"saved to Creta slot")
	game.route=0
	game.mode=true
	game.start()
	await create_timer(1.4).timeout
	check(not playing_creta(),"garage preview ended")
	game.send_key(KEY_H,true)
	game.send_key(KEY_H,false)
	await create_timer(.08).timeout
	check(game.active_slot==8 and game.sound.backend=="FMOD" and playing_creta(),"H plays saved Creta horn")
	print("Creta horn selection, Test, save and keyboard, ",failures," failures")
	if failures: quit(1)
	else: game.shutdown()
