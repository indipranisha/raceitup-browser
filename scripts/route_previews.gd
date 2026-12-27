extends SceneTree
# Capture the game's own routes for the picture picker.
const World=preload("res://src/world.gd")
const Car=preload("res://src/car.gd")
const Run=preload("res://src/run.gd")
const Profile=preload("res://src/profile.gd")
func _initialize():
	capture.call_deferred()
func capture():
	root.size=Vector2i(1200,675)
	var world=World.new()
	root.add_child(world)
	for i in ([6] if "--candy" in OS.get_cmdline_user_args() else Run.COURSES):
		var mirror=SubViewport.new()
		root.add_child(mirror)
		var race=Run.new(Profile.DEFAULTS,3,i,true,9600,123)
		race.distance=[8,44,41,48,28,0,0,0][i]
		world.driving(Car.design(i if i<5 else 0),race,mirror)
		world.draw_race(race,3,0)
		world.cam.position.y=2.2
		world.cam.fov=52
		for frame in 8: await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		img.resize(384,216,Image.INTERPOLATE_LANCZOS)
		img.save_jpg("res://assets/route%d.jpg"%i,0.93)
		if i==0:
			for view in 5:
				world.draw_race(race,view,0)
				for frame in 3: await RenderingServer.frame_post_draw
				var card=root.get_texture().get_image()
				card.resize(704,396,Image.INTERPOLATE_LANCZOS)
				card.save_jpg("res://assets/camera%d.jpg"%view,0.96)
		mirror.free()
	quit()
