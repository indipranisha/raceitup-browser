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
var health=100
var recent_loss=0
var charge=1.0
var power=0.0
var backing=StyleBoxFlat.new()

func _init():
	backing.bg_color=Color("#0b203cf0")
	backing.set_corner_radius_all(14)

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

func health_meter():
	var colour=Color("#56f3b7") if health>55 else (Color("#ffca58") if health>25 else Color("#ff7464"))
	draw_style_box(backing,Rect2(24,110,322,43))
	# Keep the percentage readable independently of the bar colour.
	var p=Vector2(49,130)
	draw_circle(p+Vector2(-5,-3),6.7,colour)
	draw_circle(p+Vector2(5,-3),6.7,colour)
	draw_colored_polygon([p+Vector2(-11,0),p+Vector2(11,0),p+Vector2(0,12)],colour)
	# A three-point scrape removes only a few pixels from the bar.
	# Show the loss briefly while the right side always reads remaining health.
	if recent_loss:
		draw_string(FONT,Vector2(68,138),"-%d%%"%recent_loss,0,-1,19,Color("#ffb390"))
	else:
		draw_string(FONT,Vector2(67,138),"Health",0,-1,17,Color.WHITE)
	for i in 10:
		var pos=Vector2(134+i*13,125)
		draw_rect(Rect2(pos,Vector2(11,13)),Color("#314661"))
		var fill=clampf(health*.1-i,0.,1.)
		if recent_loss:
			draw_rect(Rect2(pos,Vector2(11*clampf((health+recent_loss)*.1-i,0.,1.),13)),Color("#ff9881"))
		if fill>0: draw_rect(Rect2(pos,Vector2(11*fill,13)),colour)
	draw_string(FONT,Vector2(267,138),str(health)+"%",HORIZONTAL_ALIGNMENT_RIGHT,63,19,colour)

# The road in every circuit is a moving section of the same centreline used
# by the 3D renderer. Keep the approach visible when backing up as well.
const MAP_CENTRE=Vector2(117,448) # Clear the larger web steering pads.
const SCALE_Y=.70
var road
var route_line=PackedVector2Array()
var map_origin=0.

func map_point(ahead,lane=0.):
	var bend=Run.Spec.curve(road.distance+ahead,road.route)-map_origin
	return MAP_CENTRE+Vector2(bend*1.46+lane*2.48,31.-ahead*SCALE_Y)

func marker(at,rotation,shade):
	var points=PackedVector2Array()
	for v in [Vector2(0,-12),Vector2(8,9),Vector2(0,5),Vector2(-8,9)]:
		points.append(at+v.rotated(rotation))
	draw_colored_polygon(points,shade)
	points.push_back(points[0])
	draw_polyline(points,Color.WHITE,1.8,true)

func pickup_marker(p):
	var diamond=PackedVector2Array([p+Vector2.UP*6,p+Vector2.RIGHT*5,p+Vector2.DOWN*6,p+Vector2.LEFT*5])
	draw_colored_polygon(diamond,Color("#ffe34b"))
	diamond.append(diamond[0])
	draw_polyline(diamond,Color("#503000"),1.4,true)

func rival_markers(c,player):
	var occupied=[player]
	for t in road.traffic:
		if t.hidden: continue
		var p=c+t.pos*.157 if road.tour else map_point(clampf(t.d,-52.,134.),t.x)
		p=c+(p-c).limit_length(74.)
		for step in 12:
			var crowded=false
			for spot in occupied:
				if p.distance_squared_to(spot)<324.: crowded=true
			if not crowded: break
			p=c+(p-c).rotated(.28)
			if (p-c).length()<36.: p+=Vector2(19.,0.)
		if not road.tour and (t.d>134. or t.d< -52.):
			var dir=Vector2.UP if t.d>0 else Vector2.DOWN
			var tip=p+dir*15.
			draw_colored_polygon(PackedVector2Array([tip,tip-dir*5.+Vector2.LEFT*5.,tip-dir*5.+Vector2.RIGHT*5.]),Color(t.color))
		occupied.append(p)
		draw_circle(p,9.,Color(t.color),true,-1,true)
		draw_string(FONT,p+Vector2(-8,5),str(t.id),HORIZONTAL_ALIGNMENT_CENTER,16,13,Color("#09152c"))

func route_map():
	var c=MAP_CENTRE
	draw_circle(c,90,Color("#03152ace"),true,-1,true)
	draw_arc(c,88,0,TAU,80,Color("#91c9dfb0"),2,true)
	for a in 16:
		var d=Vector2.from_angle(a*TAU/16)
		draw_line(c+d*85,c+d*(79 if a%4==0 else 82),Color("#96bbd399"),1.5,true)
	if tour and road.entrant>=0:
		draw_arc(c,66,0,TAU,80,Color("#8ac3d9"),8,true)
		for i in 10: draw_circle(c+tour.radial(i*tour.STEP)*66,3,Color.WHITE)
		for item in road.pickups.nearby: pickup_marker(c+tour.radial(item.at.y/tour.R)*66.)
		draw_line(c+Vector2(59,0),c+Vector2(73,0),Color.WHITE,4)
		var arrow=c+tour.pos*.157
		rival_markers(c,arrow)
		marker(arrow,-tour.yaw,Color("#00cffa"))
		return
	if tour:
		for radius in [tour.R,tour.INNER]:
			draw_arc(c,radius*.157,0,TAU,72,Color("#8ac3d9"),5,true)
		for i in 10:
			var d=tour.radial((i+.5)*tour.STEP)
			draw_line(c+d*45,c+d*66,Color("#8ac3d9"),4,true)
			draw_circle(c+tour.radial(i*tour.STEP)*66,3,Color("#5cffb1") if tour.seen.has(i) else Color.WHITE)
		for i in tour.PASSES:
			var d=tour.radial((i+tour.PASS_OFFSET)*tour.STEP)
			draw_line(c+d*45,c+d*66,Color("#5cffb1") if tour.passes.has(i) else Color("#ef90ff"),3,true)
		for i in tour.stars.size():
			if not tour.found.has(i): draw_circle(c+tour.stars[i]*.157,2.2,Color.GOLD)
		draw_circle(c+tour.gate(tour.next_gate)*.157,5,Color("#06eeff"))
		for item in road.pickups.nearby:
			pickup_marker(c+item.at*.157)
		marker(c+tour.pos*.157,-tour.yaw,Color("#ff643b"))
		return
	if not road: return
	map_origin=Run.Spec.curve(road.distance,road.route)
	route_line.clear()
	# Clip both ends continuously so the road doesn't jump by a full
	# sample when the bend changes. Leave room for both shoulders.
	var last=map_point(-72.)
	for j in range(-8,21):
		var point=map_point(j*8.)
		var inside=point.distance_squared_to(c)<=72.*72.
		if inside!=(last.distance_squared_to(c)<=72.*72.):
			var t=Geometry2D.segment_intersects_circle(last,point,c,72.)
			if t>0. and t<1.: route_line.append(last.lerp(point,t))
		if inside: route_line.append(point)
		last=point
	draw_polyline(route_line,Color("#87c1db"),37,true)
	draw_polyline(route_line,Color("#26435c"),33,true)
	draw_polyline(route_line,Color("#97aec7"),1.4,true)
	for i in range(-5,15):
		var ahead=i*10.-fposmod(road.distance,10.)
		for lane in [-3.5,3.5]:
			var p=map_point(ahead,lane)
			if p.distance_squared_to(c)<63.*63.:
				draw_line(p,map_point(ahead+4,lane),Color("#becfdb99"),1.2,true)
	if not road.roam:
		var gap=road.finish_m-road.distance
		if gap<142.:
			var flag=map_point(gap)
			if flag.distance_squared_to(c)<63.*63.:
				for j in 8:
					for k in 2:
						draw_rect(Rect2(flag+Vector2(j*4-16,k*4-4),Vector2(4,4)),Color.WHITE if (j+k)%2 else Color("#081327"))
	for item in road.pickups.nearby:
		var p=map_point(item.at.y-road.distance,item.at.x)
		if p.distance_squared_to(c)<68.*68.: pickup_marker(p)
	if road.entrant>=0:
		rival_markers(c,map_point(0,road.x))
	for t in road.traffic:
		if road.entrant>=0: break
		if t.d < -56. or t.d>144.: continue
		var p=map_point(t.d,t.x)
		if p.distance_squared_to(c)>69.*69.: continue
		draw_circle(p,5,Color("#04142a"),true,-1,true)
		draw_circle(p,3.6,Color("#ff9a48") if t.v<0 else Color("#fffbe3"),true,-1,true)
	var at=map_point(0,road.x)
	var heading=(map_point(3,road.x)-at).angle()+PI/2+road.direction*.25
	marker(at,heading,Color("#00cffa"))

# The body contact is behind the eye in the three forward-facing views.
# Continue a few fragments into the edge of the driver's field of view.
func peripheral_sparks():
	if view in [0,4] or not road or road.shield: return
	var age=road.elapsed-road.scrape_tick
	if age<0 or age>=road.SPARK_TICKS: return
	var steady=road.opts.reduced
	var intensity=1.-smoothstep(9.,float(road.SPARK_TICKS),float(age))
	for side in [-1,1]:
		if road.scrape_point.x*side<0: continue
		var start=Vector2(0 if side<0 else 1280,330 if side<0 else 370)
		for i in (10 if steady else 17):
			var t=fposmod(i*.618+(0. if steady else road.elapsed*.056),1.)
			var angle=sin(i*37.3)*.89-.15
			var dir=Vector2(-side*cos(angle),sin(angle))
			var end=start+dir*(6.+t*(88. if steady else 155.))+Vector2(0,36.*t*t)
			var tail=end-dir*(9.+15.*fposmod(i*.47,1.))
			var fade=intensity*(1.-t)
			draw_line(tail,end,Color(1.,.28,.02,fade*.42),6.,true)
			draw_line(tail,end,Color(1.,.66,.12,fade),2.6,true)
			draw_line(tail.lerp(end,.38),end,Color(1.,.99,.81,fade),1.3,true)

# An independent shield and time bar stay visible even with no body in frame.
func shield_indicator():
	if not road or not road.shield: return
	var pulse=road.protection_strength()
	var gold=Color("#ffcb50").lerp(Color("#fff4be"),pulse)
	draw_style_box(backing,Rect2(1064,111,190,61))
	var at=Vector2(1094,139)
	var crest=PackedVector2Array()
	for v in [Vector2(0,-17),Vector2(16,-11),Vector2(14,6),Vector2(9,13),Vector2(0,19),Vector2(-9,13),Vector2(-14,6),Vector2(-16,-11)]:
		crest.append(at+v*(1.+.12*pulse))
	draw_colored_polygon(crest,gold)
	draw_polyline(PackedVector2Array([at+Vector2(-7,0),at+Vector2(-2,6),at+Vector2(8,-6)]),Color("#102444"),3.5,true)
	draw_string(FONT,Vector2(1123,140),"Shield  %ds"%ceili(float(road.shield)/Run.HZ),0,-1,20,Color.WHITE)
	draw_rect(Rect2(1124,151,112,6),Color("#425575"))
	draw_rect(Rect2(1124,151,112.*road.shield/Run.SHIELD_TICKS,6),gold)

func _draw():
	shield_indicator()
	peripheral_sparks()
	health_meter()
	instruments()
	route_map()
	if return_arrow:
		draw_colored_polygon(PackedVector2Array([Vector2(552,238),Vector2(590,204),Vector2(590,225),Vector2(640,225),Vector2(640,251),Vector2(590,251),Vector2(590,272)]),Color.GOLD)
	if view==1 and driver:
		draw_string(preload("res://assets/russo.ttf"),Vector2(125,23),driver,0,302,22,Color.WHITE)
