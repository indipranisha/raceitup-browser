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
var last_us=0
var times = []
var mirror_frames = 0
var duration=3.
var nitrox=false
var seen_views={}

func _initialize():
	boot.call_deferred()

func boot():
	root.size=Vector2i(1280,720) if "--720p" in OS.get_cmdline_user_args() else Vector2i(1920,1080)
	nitrox="--nitrox" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="): duration=clampf(float(arg.get_slice("=",1))/Run.VIEWS.size(),3.,3600.)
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
	if "--lights-off" in OS.get_cmdline_user_args():
		race.opts.auto_lights=false
		race.lamps=false
	race.base=Run.CAPS[race.level]
	world.driving(Car.design(),race,mirror)
	print("GPU ",RenderingServer.get_video_adapter_name()," ",root.size)
func _physics_process(_delta):
	if race:
		race.shield=300
		race.step(true,false,0.0,false,nitrox and race.world%900<300)
		race.events.clear()
	return false
func _process(dt):
	if not race: return false
	world.draw_race(race,view,dt)
	if warm<1.0:
		warm+=dt
		last_us=Time.get_ticks_usec()
		return false
	# The engine caps dt during stalls. Use monotonic time to include them.
	var now=Time.get_ticks_usec()
	times.append((now-last_us)*.001)
	elapsed+=(now-last_us)*.000001
	last_us=now
	if world.quality.mirror_due: mirror_frames+=1
	if not world.cam.global_transform.is_finite() or not is_finite(race.speed) or race.speed>270.01:
		printerr("FAIL nonfinite camera or invalid speed")
		quit(1)
		return true
	seen_views[view]=true
	if elapsed<duration: return false
	times.sort()
	print(world.quality.NAMES[world.quality.tier],"   View %d   %.1f fps   %.2f ms p95   %.1f mirror fps   %d calls   %d MB"%[view,times.size()/elapsed,times[int(times.size()*0.95)],mirror_frames/elapsed,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.MEMORY_STATIC)/1048576])
	view+=1
	warm=0.0
	elapsed=0.0
	mirror_frames=0
	times.clear()
	if view==Run.VIEWS.size(): quit(int(seen_views.size()!=Run.VIEWS.size()))
	return false
