extends Control
var view = 0
var tour
var driver = ""
var gear="N"
var return_arrow=false
const Run=preload("run.gd")
const CLUSTER=preload("res://assets/cluster.png")
const FONT=preload("res://assets/russo.ttf")
var speed=0.0
var charge=1.0
var power=0.0
func instruments():
	if view!=1:
		draw_texture_rect(CLUSTER,Rect2(484,589,312,120),false)
		var origin=Vector2(640,763)
		var start=deg_to_rad(-138.0)
		var end_angle=start+deg_to_rad(96.0)*clampf(absf(speed)/Run.FULL_SPEED,0.0,1.0)
		var ink=Color("#51f4ff").lerp(Color("#ffc247"),power)
		if absf(speed)>0:
			draw_arc(origin,162,start,end_angle,60,Color(ink,.16),12,true)
			draw_arc(origin,162,start,end_angle,60,ink,5,true)
		var v=Vector2.from_angle(end_angle)
		draw_line(origin+v*147,origin+v*168,Color("#ff6545"),5,true)
		draw_line(origin+v*148,origin+v*168,Color.WHITE,1.6,true)
		draw_string(FONT,Vector2(566,671),gear,0,-1,21,ink)
		draw_string(FONT,Vector2(681,671),"km/h",0,-1,14,Color("#c5d9ec"))
	else:
		draw_rect(Rect2(519,668,242,34),Color("#06101ce8"))
	draw_string(FONT,Vector2(535,697),"N2O",0,-1,16,Color("#72f4fc"))
	for k in 16:
		var pos=Vector2(582+k*10.4,685)
		draw_rect(Rect2(pos,Vector2(8.3,11)),Color("#2c485a"))
		var amount=clampf(charge*16-k,0,1)
		if amount>0:
			draw_rect(Rect2(pos,Vector2(8.3*amount,11)),Color("#28edcd").lerp(Color("#76dcff"),k/15.0))

func _draw():
	instruments()
	if tour:
		var mid=Vector2(103,464)
		draw_circle(mid,71,Color("#112747cc"))
		for radius in [tour.R,tour.INNER]:
			draw_arc(mid,radius*.133,0,TAU,72,Color("#a2d8e7"),3,true)
		for i in 10:
			var d=tour.radial((i+.5)*tour.STEP)
			draw_line(mid+d*38,mid+d*56,Color("#a2d8e7"),2,true)
			draw_circle(mid+tour.radial(i*tour.STEP)*56,3,Color("#5cffb1") if tour.seen.has(i) else Color.WHITE)
		for i in tour.stars.size():
			if not tour.found.has(i): draw_circle(mid+tour.stars[i]*.133,2.1,Color.GOLD)
		draw_circle(mid+tour.gate(tour.next_gate)*.133,4,Color("#06eeff"))
		var p=mid+tour.pos*.133
		var n=tour.facing(tour.yaw)
		draw_colored_polygon([p+n*10,p-n*6+n.orthogonal()*7,p-n*6-n.orthogonal()*7],Color("#ff5854"))
	if return_arrow:
		draw_colored_polygon(PackedVector2Array([Vector2(552,238),Vector2(590,204),Vector2(590,225),Vector2(640,225),Vector2(640,251),Vector2(590,251),Vector2(590,272)]),Color.GOLD)
	if view==1 and driver:
		draw_string(preload("res://assets/russo.ttf"),Vector2(125,23),driver,0,302,22,Color.WHITE)
