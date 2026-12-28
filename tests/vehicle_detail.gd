extends SceneTree
# Geometry and motion checks for the player and the cheaper opponent cars.
const Car=preload("res://src/car.gd")
const Handling=preload("res://src/handling.gd")
var failed=0

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failed+=1

func _initialize():
	exercise.call_deferred()

func exercise():
	for model in Car.TYPES.size():
		var design=Car.design(model)
		var player=Car.new()
		root.add_child(player)
		player.build(design)
		var driver=player.helmet
		var body=Handling.new(model)
		body.steer_angle=.29
		body.yaw_rate=.31
		body.pitch=.05
		player.suspension(body,1.)
		check(driver.rotation.y<-.1 and driver.rotation.x<0.,"driver looks into turn")
		player.suspension(body,.4)
		check(driver.rotation.is_zero_approx(),"reduced motion")
		player.free()
		var rival=Car.new()
		root.add_child(rival)
		rival.build(design,true)
		rival.near_wheels(95.,1)
		check(rival.wheels.all(func(w):return not w[0].visible),"far wheels disabled")
		if model>=5:
			check(rival.distant_tyres.visible and rival.distant_tyres.get_child_count()==1,"one distant tyre batch")
		rival.near_wheels(4.,1)
		check(not rival.distant_tyres or not rival.distant_tyres.visible,"near wheels only")
		body.dent(1.,.2,26)
		var state={"revision":body.revision,"damaged":true,"dents":body.dents,"steer":.16,"pitch":.04,"roll":-.03}
		rival.rival_pose(state,false)
		check(rival.lacquer.get_shader_parameter("damaged") and rival.rotation.x>0.,"rival damage and tilt")
		check(is_equal_approx(rival.wheels[0][0].rotation.y,-.16),"rival wheel angle")
		rival.free()
	print("Vehicle detail failures ",failed)
	quit(int(failed>0))
