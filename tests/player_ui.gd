extends SceneTree
# Requires a fresh installation inside an isolated qa-home. Optional --live
# reports an older test version and observes the real signed release response.
# Never calls the download or install actions.
var game
var failures=0
func _initialize():
	test.call_deferred()
func check(ok,label):
	print(label, " ",ok)
	if not ok: failures+=1
func snap(label):
	for i in 3: await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.resize(880,495,Image.INTERPOLATE_LANCZOS)
	img.save_png("user://"+label+".png")
func enter(n):
	for field in game.ui.get_children():
		if field is LineEdit:
			field.text=n
			field.text_submitted.emit(n)
			return
	check(false,"Missing name field")
func test():
	root.size=Vector2i(1280,720)
	var home=OS.get_environment("RACEITUP_QA_HOME")
	var data=load("res://src/install_paths.gd").data_dir()
	if "qa-home" not in home or not data.begins_with(home+"/") or not OS.get_user_data_dir().begins_with(home+"/") or FileAccess.file_exists(data+"/profile.json"):
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	var s=game.updates.service
	var live="--live" in OS.get_cmdline_user_args()
	if live: s.current="0.6.3"
	root.add_child(game)
	check(game.page=="players","First start")
	await snap("first")
	enter("Alex")
	check(game.page=="home" and game.data.player=="Alex","Save initial")
	await create_timer(.53).timeout
	await snap("intro")
	if live:
		for i in 100:
			if s.state=="available": break
			await create_timer(.24).timeout
		check(game.updates.dot.visible and s.state=="available","Home update dot "+s.state+" "+s.message)
	else:
		s.http.cancel_request()
		s.offer={"version":"test"}
		s.transition("available")
		check(game.updates.dot.visible,"Update notice without opening the menu")
		s.offer={}
		s.transition("current")
		check(not game.updates.dot.visible,"Remove notice for an up-to-date install")
	await snap("menu")
	var rot=game.world.spin
	var down=InputEventMouseButton.new()
	down.button_index=MOUSE_BUTTON_LEFT
	down.position=Vector2(500,409)
	down.pressed=true
	game._input(down)
	var drag=InputEventMouseMotion.new()
	drag.relative=Vector2(120,0)
	game._input(drag)
	down.pressed=false
	game._input(down)
	check(game.world.spin!=rot and game.rotating==-1,"Drag")
	game.drive_menu()
	game.pick_map(6)
	await snap("maps")
	game.data.slot=6
	game.start()
	game.run.start=0
	game.run.world=9600
	game.run.elapsed=600
	game.send_key(KEY_W,true)
	await create_timer(1.8).timeout
	game.send_key(KEY_W,false)
	await snap("candy")
	game.run.active=10200
	game.run.elapsed=10250
	game.run.distance=2000
	game.run.finished=true
	game.results()
	game.start()
	game.players.choose(game)
	await snap("switch")
	enter("Sam")
	check(game.data.player=="Sam" and game.page=="race" and game.run.elapsed==0 and not game.data.records,"Isolated second player")
	game.run.active=10190
	game.run.elapsed=10240
	game.run.distance=2000
	game.run.finished=true
	game.results()
	game.home()
	game.records()
	await snap("personal")
	for item in game.ui.get_children():
		if item is Label and "Alex" in item.text: check(false,"personal isolation")
	game.players.global_board(game)
	await snap("global")
	var names=[]
	for item in game.ui.get_children():
		if item is Label and item.text in ["Alex","Sam"]: names.append(item.text)
	check(names==["Sam","Alex"],"Global sorted by fastest finish")
	var profile=load("res://src/profile.gd").new(game.profile.file)
	check(not profile.warning and profile.players()==["Alex","Sam"] and profile.scores("Alex").size()==1 and profile.scores("Sam").size()==1,"Both players after restart")
	print("Failures ",failures)
	if failures: quit(1)
	else: game.shutdown()
