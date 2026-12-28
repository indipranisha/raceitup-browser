extends Node3D
# Three overlapping, reusable bursts. No per-fragment nodes or physics bodies.
const SIZE=72
var bursts=[]
var last=-100
var cursor=0
var was_steady=false

func _ready():
	var mesh=QuadMesh.new()
	for i in 3:
		var item=MultiMeshInstance3D.new()
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.custom_aabb=AABB(Vector3(-5,-2,-4),Vector3(10,6,26))
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=SIZE
		for k in SIZE: mm.set_instance_transform(k,Transform3D.IDENTITY)
		item.multimesh=mm
		var material=ShaderMaterial.new()
		material.shader=preload("sparks.gdshader")
		item.material_override=material
		item.visible=false
		add_child(item)
		bursts.append({"item":item,"tick":-100})

func draw_contact(r,body,tier):
	var age=r.elapsed-r.scrape_tick
	visible=not r.shield and age>=0 and age<r.SPARK_TICKS
	if not visible: return
	transform=body
	# Reduced motion keeps a fixed fan of glowing flecks at the contact.
	# Keep the final burst visible briefly during repair, until it fades.
	var steady=r.opts.reduced
	var bumper=absf(r.scrape_point.z)>=r.Spec.LENGTH[r.model]-.001
	if steady!=was_steady:
		for b in bursts: b.tick=-100
		cursor=0
		last=-100
		was_steady=steady
	if last!=r.scrape_tick and (steady or r.scrape_tick-last>=7 or bumper or r.recovery or r.elapsed==r.rub_start):
		var burst=bursts[0 if steady else cursor]
		if not steady: cursor=(cursor+1)%bursts.size()
		last=r.scrape_tick
		burst.tick=last
		var mat=burst.item.material_override
		mat.set_shader_parameter("source",r.scrape_point)
		mat.set_shader_parameter("slip",r.scrape_speed)
		mat.set_shader_parameter("impact",bumper)
		mat.set_shader_parameter("half_width",r.Spec.WIDTH[r.model])
		mat.set_shader_parameter("seed",12. if steady else float(last%233))
		mat.set_shader_parameter("rear",r.Spec.LENGTH[r.model])
		mat.set_shader_parameter("steady",steady)
	for b in bursts:
		var elapsed=r.elapsed-b.tick
		b.item.visible=elapsed>=0 and elapsed<r.SPARK_TICKS and (not steady or b.item==bursts[0].item)
		if b.item.visible:
			b.item.multimesh.visible_instance_count=[0,18,42,SIZE][tier]
			b.item.material_override.set_shader_parameter("age",(elapsed+.65)/60.)
