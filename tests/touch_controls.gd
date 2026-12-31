extends SceneTree
# Drive the same input path used by web and native touch screens.
const Profile=preload("res://src/profile.gd")
var game
var failures=0

func _initialize():
	exercise.call_deferred()

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func step():
	game._physics_process(1.0/60.)

func exercise():
	var path="user://touch-qa-%d.json"%Time.get_ticks_usec()
	game=load("res://main.tscn").instantiate()
	game.profile=Profile.new(path)
	game.profile.data.options.mute=true
	root.add_child(game)
	game.smoke=true
	game.ui.touch_controls=true
	game.mode=true
	game.tier=4
	game.start()
	if OS.has_feature("web"):
		# The browser builds scenery over multiple frames before accepting input.
		for frame in 160:
			if game.page=="race": break
			await process_frame
			RenderingServer.frame_post_draw.emit()
		if game.page!="race":
			printerr("FAIL browser drive did not start")
			quit(1)
			return
	var r=game.run
	r.start=0
	game.keys[KEY_SHIFT]=true
	step()
	check(not r.throttle and not r.boost,"Shift alone stays a modifier")
	game.keys.clear()
	game.smoke_press(0,"boost",true)
	step()
	check(r.throttle and r.boost and r.speed>0 and r.fuel<6000,"bolt launches from rest")
	var fuel=r.fuel
	var mouse=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	mouse.device=InputEvent.DEVICE_ID_EMULATION
	mouse.position=game.pads.boost.get_global_rect().get_center()
	game._input(mouse)
	var drag=InputEventScreenDrag.new()
	drag.index=0
	drag.position=game.pads.forward.get_global_rect().get_center()
	game._input(drag)
	step()
	check(r.throttle and not r.boost and r.fuel>fuel,"sliding to Go stops consumption")
	drag.position=mouse.position
	game._input(drag)
	game.smoke_press(1,"right",true)
	step()
	check(r.boost and r.direction>0,"steer while boosting")
	game.smoke_press(0,"boost",false)
	step()
	check(not r.throttle and not r.boost and r.direction>0,"release bolt independently")
	game.smoke_press(1,"right",false)
	game.smoke_press(0,"forward",true)
	step()
	check(r.throttle and not r.boost,"Go alone")
	game.smoke_press(0,"forward",false)
	mouse.device=0
	game._input(mouse)
	step()
	check(r.throttle and r.boost,"mouse on bolt")
	mouse.pressed=false
	game._input(mouse)
	step()
	check(not r.throttle and not r.boost,"mouse release")
	game.keys[KEY_UP]=true
	game.keys[KEY_SHIFT]=true
	step()
	check(r.boost,"keyboard accelerator with Shift")
	game.keys.clear()
	game.smoke_press(0,"boost",true)
	r.fuel=20
	step()
	step()
	check(r.throttle and not r.boost and r.fuel>0,"empty tank leaves normal acceleration")
	game.pause()
	game.resume()
	step()
	check(not r.throttle and not r.boost,"pause clears the accelerator")
	drag.position=game.pads.boost.get_global_rect().get_center()
	game._input(drag)
	step()
	check(not r.throttle and not r.boost,"old drag after resume ignored")
	game.smoke_press(0,"forward",true)
	game.smoke=false
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(game.page=="pause" and game.fingers.is_empty(),"background clears controls")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.resume()
	step()
	check(not r.throttle,"fresh press required after interruption")
	game.smoke_press(0,"forward",true)
	game.smoke_press(1,"left",true)
	game.browser_event(["rotate"])
	check(game.page=="pause" and game.fingers.is_empty(),"rotation clears both touches")
	game.resume()
	game._input(drag)
	step()
	check(not r.throttle and not r.boost,"rotation rejects stray drag")
	game.browser_event(["rotate"])
	check(game.page=="race","idle resize leaves drive running")
	game.smoke_press(1,"boost",true)
	game.browser_event(["hidden"])
	game.browser_event(["hidden"])
	game.browser_event(["visible"])
	check(game.page=="pause" and not game.backgrounded and game.fingers.is_empty(),"page restore stays paused")
	game.resume()
	step()
	check(not r.throttle and not r.boost,"fresh input after restoring page")
	game.page="closing"
	game.sound.shutdown()
	await game.sound.drain()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("Touch controls: ",failures," failures")
	quit(int(failures>0))
