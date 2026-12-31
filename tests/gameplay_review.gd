extends SceneTree
# Run against an isolated test profile. No reads or writes to the driver's file.
const Profile=preload("res://src/profile.gd")
const Run=preload("res://src/run.gd")
const Album=preload("res://src/collection.gd")
var failures=0
var checks=0
var game
var save_path="user://review-%s.json"%Time.get_ticks_usec()

func check(ok,message):
	checks+=1
	if not ok:
		printerr("FAIL ",message)
		failures+=1

func press(caption):
	for child in game.ui.get_children():
		if child.visible and child is Button and child.text.nocasecmp_to(caption)==0 and not child.disabled:
			child.pressed.emit()
			return
	check(false,"Missing button "+caption+" on "+game.page)

func _initialize():
	test.call_deferred()

func drive():
	if game.page=="grid_intro": game.end_intro()
	game.keys[KEY_W]=true
	for tick in 16000:
		if game.page!="race": break
		var t=tick-180
		if t>=240 and (t-240)%1500<300: game.keys[KEY_SHIFT]=true
		else: game.keys.erase(KEY_SHIFT)
		game._physics_process(1./60)
		if tick==550:
			game.update_hud(0)
			var rival=game.field.order[1 if game.field.rank==1 else game.field.rank-2]
			check(game.hud.gap.text.begins_with(game.field.NAMES[rival]+" "),"gap names the adjacent rival")
			check(game.hud.gap.text.contains("m") and game.hud.hint.text.contains("Lane"),"target and line")
	check(game.page=="computer_results","race completed")
	for tick in 10000:
		if game.field.cars[game.field.order.back()].finished: break
		game._physics_process(1./60)

func test():
	game=load("res://main.tscn").instantiate()
	game.profile=Profile.new(save_path)
	game.profile.data.options.mute=true
	game.profile.data.player="Test"
	game.profile.data.unlocked=4
	root.add_child(game)
	game.smoke=true
	game.set_physics_process(false)
	game.set_process(false)
	game.drive_menu()
	game.race_menu.open(game)
	game.tier=4
	game.route=6
	game.race_menu.seed_value=311830
	game.race_menu.skill=2
	game.race_menu.day=1
	game.start_computer()
	await wait_for_launch(game)
	var grid=game.field.grid.duplicate()
	drive()
	var first=game.field.cars[0].finish_us
	var items=game.field.cars[0].pickups.count
	press("Rematch")
	await wait_for_launch(game)
	check(game.page=="race" and game.field.grid==grid and game.run.start==180,"immediate same-grid rematch")
	drive()
	check(first==game.field.cars[0].finish_us,"identical rematch")
	var saved=Profile.new(save_path)
	var cards=Album.bests(saved.data.records,saved.data.competition)
	print("CANDY ",items," cards ",cards," finishes ",saved.data.competition.finishes)
	check(items>0 and cards[6]==items and cards[Album.Art.CUP]==1,"best item and trophy survive reload")
	check(saved.data.stamps.is_empty() and saved.data.competition.finishes==2,"separate results")
	game.home()
	game.drive_menu()
	game.choose_mode(true)
	game.pick_level(2)
	game.start()
	await wait_for_launch(game)
	game.keys[KEY_W]=true
	for tick in 300: game._physics_process(1./60)
	game.pause()
	press("Hide goal")
	check(game.run.goal_hidden,"dismiss goal")
	game.pause()
	press("New goal")
	check(not game.run.goal_hidden and game.run.goal_start==game.run.elapsed,"new goal")
	game.run.pickups.count+=5
	game._physics_process(1./60)
	check(game.run.goal_won and game.run.goal_wins==1,"goal completed")
	game.run.locked=true
	game.run.fuel=6000
	game.update_hud(0)
	check(game.hud.nitro.text.contains("Release"),"full tank still shows release cue")
	game.run.crash()
	for tick in 60: game._physics_process(1./60)
	game.update_hud(0)
	press("Rejoin")
	for tick in 2: game._physics_process(1./60)
	check(game.run.recovery==0 and game.run.health==100 and game.run.shield>0,"quick safe rejoin")
	game.pause()
	game.leave(game.home)
	game.random_roam()
	RenderingServer.force_draw(false)
	press("Reroll")
	RenderingServer.force_draw(false)
	press("Drive now")
	await wait_for_launch(game)
	check(game.page=="race" and game.random_session and game.run.start==0,"shuffle shortcut")
	game.pause()
	game.leave(game.home)
	game.drive_menu()
	game.world_tour()
	await wait_for_launch(game)
	check(game.run.opts.junctions,"junctions on by default")
	game.pause()
	game.settings()
	press("Driving aids")
	game.change_aid("junctions")
	check(not game.run.opts.junctions,"independent junction toggle")
	game.change_aid("junctions")
	game.change_aid("compact")
	press("Back")
	press("Done")
	check(game.page=="pause","settings return to paused drive")
	game.resume()
	game.update_hud(0)
	check(not game.pads.forward.visible and game.run.tour.guidance(true).contains("star"),"compact and guided")
	game.pause()
	game.leave(game.home)
	# Exercise all stages from the final stamp, including persistence.
	game.data.stamps=range(34)
	game.drive_menu()
	game.choose_mode(false)
	game.route=7
	game.tier=4
	game.start()
	await wait_for_launch(game)
	game.keys[KEY_W]=true
	for tick in 16000:
		if game.page!="race": break
		game._physics_process(1./60)
	check(game.page=="results" and game.data.stamps.size()==35,"final stamp")
	press("Best details")
	check(game.page=="improvements","named personal bests")
	press("Podium")
	game.leave(game.home)
	check(game.page=="champion","finale")
	press("Start cup")
	await wait_for_launch(game)
	for i in 3:
		check(game.route==game.CUP_ROUTES[i],"cup route")
		drive()
		press("Standings")
		check(game.page=="cup" and game.cup_scores.reduce(func(a,b):return a+b,0)==11*(i+1),"standings")
		if i<2: press("Next race")
		await wait_for_launch(game)
	print("CUP ",game.cup_scores)
	press("Home")
	check(game.cup_round==-1,"cup exits")
	var p=Profile.new(save_path)
	check(p.data.stamps.size()==35 and p.data.competition.finishes==5,"cup results saved")
	check(p.switch_player("Second") and not p.medal_total() and not p.data.competition,"separate player")
	check(p.switch_player("Test") and p.data.competition.finishes==5,"restore driver")
	print("Gameplay review ",checks," checks, ",failures," failures")
	quit(int(failures>0))

# Browser scenery is constructed over multiple frames before the countdown.
func wait_for_launch(scene):
	for frame in 160:
		if scene.page!="loading": return
		await process_frame
		if DisplayServer.get_name()=="headless": RenderingServer.frame_post_draw.emit()
	check(false,"scenery loading timed out")
