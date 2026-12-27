extends SceneTree
# Run with a temporary HOME and RACEITUP_QA_HOME pointing at the same qa-home.
const Album=preload("res://src/collection.gd")
const Run=preload("res://src/run.gd")
var game
var failures=0
var output=OS.get_environment("RACEITUP_QA_HOME")

func _initialize():
	verify.call_deferred()

func check(ok,what):
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func snap(label):
	for i in 2:
		await process_frame
		RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(output+"/"+label+".png")

func press(caption):
	for n in game.ui.get_children():
		if n is Button and (n.text==caption or n.tooltip_text.begins_with(caption+" • ")):
			n.pressed.emit()
			return
	check(false,"missing button "+caption)

func verify():
	if not "qa-home" in output or not OS.get_user_data_dir().begins_with(output+"/"):
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	game.profile=load("res://src/profile.gd").new("user://collection-test.json")
	root.add_child(game)
	game.set_physics_process(false)
	game.smoke=true
	game.introduction=false
	game.opts.reduced=true
	game.opts.view=0
	game.data.player="Alex"
	game.data.clock=11000
	game.data.records={}
	game.home()
	game.records()
	press("Collection")
	check(game.page=="collection","collection reachable with no scores")
	await snap("new-driver")
	for id in Album.SERIES:
		var tex=Album.Art.artwork(id)
		check(tex.get_width()==640 and tex.get_image().has_mipmaps(),"sharp art "+str(id))
		press(Album.title(id))
		check(game.page=="collectible","open "+str(id))
		if id==7: await snap("miniature")
		press("Next")
		press("Previous")
		game.back.call()
		check(game.page=="collection","return from detail")
	game.back.call()
	check(game.page=="records","back to records")
	var events={"Sunny Coast · old":{},"Sunny Coast · two":{"pickups":{"value":8.0}},
		"Sunny Coast · three":{"pickups":{"value":5}}}
	check(Album.bests(events)[0]==8,"best per driver, no duplicate counts")
	game.home()
	for i in Album.SERIES.slice(0,8):
		game.mode=i==5
		game.route=i
		game.tier=0
		game.start()
		game.tutorial=[true,true,true]
		var r=game.run
		r.start=0
		r.elapsed=300
		r.active=300
		var item=r.pickups.nearby[0]
		if r.tour:
			item.at=r.tour.ahead_on_road(12,-5.25)
			r.tour.found[0]=true
		else:
			r.x=item.at.x
			r.prev_x=r.x
			r.distance=item.at.y-12
			r.prev_distance=r.distance
		game.update_hud(0)
		await snap("route"+str(i))
		r.pickups.count=i+1
		r.finished=not r.tour
		game.leave(game.home)
	var stats=Album.bests(game.data.records)
	check(Album.bests(game.Profile.new("user://collection-test.json").data.records)==stats,"collection after reload")
	check(stats==[1,2,3,4,5,6,7,8,1,1],"eight route bests, stars and cup")
	game.records()
	press("Collection")
	await snap("collection")
	check(game.profile.switch_player("Sam"),"switch player")
	check(Album.bests(game.data.records).count(0)==10,"separate collections")
	check(game.profile.switch_player("Alex") and Album.bests(game.data.records)==stats,"restore bests")
	print("Collection failures ",failures)
	quit(int(failures>0))
