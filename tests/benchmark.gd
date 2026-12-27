extends SceneTree
# Graphical benchmark. Never use the player's profile.
const World = preload("res://src/world.gd")
const Car = preload("res://src/car.gd")
const Run = preload("res://src/run.gd")
const Profile = preload("res://src/profile.gd")
var world = World.new()
var race
var view = 0
var warm = 0.0
var elapsed = 0.0
var times = []
var mirror_frames = 0
var total = 0.0

func _initialize():
	boot.call_deferred()

func boot():
	root.size=Vector2i(1920,1080)
	root.add_child(world)
	var mirror = SubViewport.new()
	mirror.size=Vector2i(490,132)
	mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(mirror)
	var pref=Profile.DEFAULTS.duplicate()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--preset="): pref.graphics=clampi(int(a.get_slice("=",1)),0,3)
	var route=5 if "--tour" in OS.get_cmdline_user_args() else 3
	if "--candy" in OS.get_cmdline_user_args(): route=6
	if "--park" in OS.get_cmdline_user_args(): route=7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="): route=clampi(int(a.get_slice("=",1)),0,Run.MAPS.size()-1)
	race=Run.new(pref,4,route,true,26000,123)
	race.start=0
	race.base=Run.CAPS[race.level]
	world.driving(Car.design(),race,mirror)
	print("GPU ",RenderingServer.get_video_adapter_name()," ",root.size)
func _physics_process(_delta):
	if race:
		race.shield=300
		race.step(true,false,0.0,false,false)
	return false
func _process(dt):
	if not race: return false
	world.draw_race(race,view,dt)
	if warm<1.0:
		warm+=dt
		return false
	times.append(dt*1000)
	elapsed+=dt
	if world.quality.mirror_due: mirror_frames+=1
	if elapsed<3.0: return false
	times.sort()
	print(world.quality.NAMES[world.quality.tier],"   View %d   %.1f fps   %.2f ms p95   %.1f mirror fps   %d calls   %d MB"%[view,times.size()/elapsed,times[int(times.size()*0.95)],mirror_frames/elapsed,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.MEMORY_STATIC)/1048576])
	view+=1
	warm=0.0
	elapsed=0.0
	mirror_frames=0
	times.clear()
	if view==5: quit()
	return false
