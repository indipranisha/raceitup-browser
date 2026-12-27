extends Control
# The real garage car rolls into its display position. Sparkles are brief,
# staggered reflections along its path, drawn without a post-process pass.
const TRAVEL_SECONDS=1.72
var age=0.0
var car
var start_pos
var end_pos
var heading
var distance=0.0
var specks=[]
func begin(vehicle):
	car=vehicle
	end_pos=car.position
	heading=car.rotation.y
	start_pos=end_pos+car.basis.z*5.8
	var rng=RandomNumberGenerator.new()
	rng.seed=317
	for i in 42:
		specks.append([rng.randf_range(.13,1.35),rng.randf_range(.28,.71),Vector2(rng.randf_range(220,1110),rng.randf_range(287,502)),rng.randf_range(2,7),rng.randf_range(34,104)])
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,720)
	_process(0)
func finish():
	if is_instance_valid(car):
		car.position=end_pos
		car.rotation.y=heading
		car.rotation.x=0
		car.roll(0,0)
	set_process(false)
	queue_free()
func _process(dt):
	if not is_instance_valid(car): queue_free(); return
	age+=dt
	var t=clampf(age/TRAVEL_SECONDS,0,1)
	var travel=1.0-pow(1.0-t,2.35)
	car.position=start_pos.lerp(end_pos,travel)
	car.rotation.y=heading+.065*sin(PI*travel)
	# Pitch into the stop, then damp the small rebound.
	var settle=maxf(0.,age-1.19)
	car.rotation.x=-.012*sin(PI*t)+.009*sin(12.*settle)*exp(-5.*settle)
	car.roll(travel*5.8-distance,.17*sin(PI*travel))
	distance=travel*5.8
	queue_redraw()
	if age>=2.15: finish()
func _draw():
	for s in specks:
		var t=(age-s[0])/s[1]
		if t<=0 or t>=1: continue
		var v=sin(t*PI)
		var p=s[2]+Vector2(-s[4]*t,-37*t-12*sin(t*PI))
		var radius=s[3]*v
		var color=Color(1,.88,.58,.73*v)
		draw_circle(p,2.2*radius,Color(1,.82,.4,.065*v))
		for a in 2:
			var d=Vector2.from_angle(t*.54+a*PI/2)*radius
			draw_line(p-d,p+d,color,1.4,true)
		draw_circle(p,radius*.31,Color(1,1,1,v))
