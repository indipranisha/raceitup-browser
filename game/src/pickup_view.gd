extends Node3D
const Tour=preload("tour.gd")
const FILES=["shell","apple","pine","prism","snowflake","globe","toffee","car","star","cup"]
const STAR=8
const CUP=9
const WIDTHS=[2.56,2.02,2.27,2.08,2.34,2.25,2.66,2.86,2.24]
var pool=[]

static func artwork(id):
	return load("res://assets/collectibles/%s.png"%FILES[id])

# The Cycles studio render keeps fine edges at a distance, including in the
# rear-view mirror. Billboarding is per camera, with normal depth testing.
static func piece(id):
	var n=Sprite3D.new()
	n.texture=artwork(id)
	n.pixel_size=WIDTHS[id]/n.texture.get_width()
	n.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	n.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.shaded=false
	return n

func build(route,closed=false):
	var fade=Gradient.new()
	fade.offsets=PackedFloat32Array([0,.45,.74,1])
	fade.colors=PackedColorArray([Color("#110a08a0"),Color("#17101e81"),Color("#ffac402e"),Color.TRANSPARENT])
	var texture=GradientTexture2D.new()
	texture.gradient=fade
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=Vector2(.5,1)
	texture.use_hdr=false
	texture.width=96
	texture.height=96
	for i in (1 if route==5 and not closed else 4):
		var pivot=Node3D.new()
		add_child(pivot)
		pivot.add_child(piece(route))
		var shadow=Sprite3D.new()
		shadow.texture=texture
		shadow.pixel_size=.029
		shadow.rotation.x=-PI/2
		shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(shadow)
		pool.append(pivot)

func sync(world,r):
	var time=r.elapsed/60.
	for i in pool.size():
		var pivot=pool[i]
		pivot.visible=i<r.pickups.nearby.size()
		if not pivot.visible: continue
		var item=r.pickups.nearby[i]
		var p=item.at
		if r.tour:
			if r.entrant>=0: p=Tour.radial(p.y/Tour.R)*(Tour.R+p.x)
			pivot.position=Tour.point(p)+Vector3.UP*.28
		else:
			var bank=world.Handling.crossfall(p.y,r.route)
			pivot.position=world.road_at(p.y)+Vector3(p.x,.16+p.x*bank,0)
			pivot.get_child(1).rotation.z=atan(bank)
		var object=pivot.get_child(0)
		object.position.y=1.34 if r.opts.reduced else 1.34+.11*sin(time*3.1+item.id)
