extends SceneTree
const Tour=preload("res://src/tour.gd")
const Run=preload("res://src/run.gd")
const Profile=preload("res://src/profile.gd")
var failures=0
func check(value,label):
	if value: return
	printerr("FAIL ",label)
	failures+=1

func _initialize(): test.call_deferred()
func test():
	var dir=ProjectSettings.globalize_path("user://tour-test-"+str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(dir)
	var game=load("res://main.tscn").instantiate()
	game.profile=Profile.new(dir.path_join("profile.json"))
	root.add_child(game)
	game.smoke=true
	game.opts.graphics=3
	game.opts.hints=false
	game.opts.mute=true
	game.data.clock=9000
	game.data.posters=[0,1,2,3,4,5]
	var ads=game.world.ads
	ads.refresh(game.profile)
	game.world_tour()
	var seen={}
	for sector in game.world.tour_view.details:
		for node in sector.find_children("*","MeshInstance3D",true,false):
			if node.get_parent().name not in ["Hoarding","Poster"]: continue
			for design in ads.selected:
				if node.material_override==ads.material(design,node.get_parent().name=="Poster"):
					seen[design]=true
	check(seen.size()==6,"all selected designs appear in World Tour")
	var r=game.run
	r.start=0
	var t=r.tour
	game.update_hud(0.)
	check(game.hud.star.texture!=null and game.hud.stars.text=="0 / 30" and game.hud.score.text.ends_with(" pts"),"tour counter uses a separate star graphic")
	var output=ProjectSettings.globalize_path("res://../.tools/v06")
	DirAccess.make_dir_recursive_absolute(output)
	for id in 10:
		t.yaw=Tour.STEP*id-.266
		t.pos=Tour.radial(t.yaw)*(Tour.R-3.5)
		t.before=t.pos
		t.old_yaw=t.yaw
		r.elapsed=610
		r.shield=0
		for frame in 6: await process_frame
		check(t.region==id and game.world.cam.global_transform.is_finite(),"zone %d"%id)
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(output+"/zone%d.png"%id)
	for view in 4:
		game.drive_view=view
		await process_frame
		check(game.world.cockpit.visible==(view==1),"tour view")
	game.leave(game.home)
	game.settings()
	game.open_posters()
	for frame in 4: await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(output+"/posters.png")
	game.about()
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(output+"/about.png")
	check(game.page=="about","About screen")
	var buttons=[]
	for item in game.ui.get_children():
		check(not item is RichTextLabel,"no scrolling notices on About")
		if item is Button and item.text:
			buttons.append(item.text)
		if item is Label:
			check(not item.text.contains("Made with") and not item.text.contains("Developed by"),"no extra credits")
	check(buttons==[game.WEBSITE,"Developer website","GitHub"],"only the three About links")
	game.back.call()
	check(game.page=="settings","About returns to Settings")
	for file in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)
	print("WORLD TEST ",failures," failures, audio ",game.sound.backend)
	quit(int(failures>0))
