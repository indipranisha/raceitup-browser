extends RefCounted
# Primitive meshes share materials. Small static pieces are joined per material.
static var materials = {}
static func paint(value, gloss=0.48, metal=0.0, glow=0.0):
	if value is Material: return value
	var id = str(value,gloss,metal,glow)
	if materials.has(id): return materials[id]
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(value)
	m.roughness = gloss
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow>0:
		m.emission_enabled = true
		m.emission = Color(value)
		m.emission_energy_multiplier = glow
	if materials.size()<200: materials[id] = m
	return m

static func add(parent, mesh, pos, mat, rot=Vector3.ZERO):
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint(mat)
	parent.add_child(node)
	node.position = pos
	node.rotation = rot
	return node

static func box(parent,pos,size,mat,rot=Vector3.ZERO):
	var mesh = BoxMesh.new()
	mesh.size = size
	return add(parent,mesh,pos,mat,rot)

static func cyl(parent,pos,r,h,mat,top=-1.0,sides=16,rot=Vector3.ZERO):
	var mesh = CylinderMesh.new()
	mesh.radial_segments = sides
	mesh.rings = 0
	mesh.bottom_radius = r
	mesh.top_radius = r if top<0 else top
	mesh.height = h
	return add(parent,mesh,pos,mat,rot)

static func oval(parent,pos,size,mat):
	var mesh = SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	var n = add(parent,mesh,pos,mat)
	n.scale = size*2
	return n

static func quad(st,a,b,c,d,n):
	for v in [a,b,c,a,c,d]:
		st.set_normal(n)
		st.add_vertex(v)

# Cross sections in the horizontal plane. Each includes height, half width, nose and tail.
static func shell(parent,rings,mat):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev = []
	for row in rings:
		var y = row[0]
		var w = row[1]
		var f = row[2]
		var r = row[3]
		var cut = minf(w*0.3,(r-f)*0.22)
		var points = []
		for p in [[-w+cut,f],[w-cut,f],[w-cut*0.25,f+cut*0.25],[w,f+cut],[w,r-cut],[w-cut*0.25,r-cut*0.25],[w-cut,r],[-w+cut,r],[-w+cut*0.25,r-cut*0.25],[-w,r-cut],[-w,f+cut],[-w+cut*0.25,f+cut*0.25]]:
			points.append(Vector3(p[0],y,p[1]))
		for i in 12:
			var j = (i+1)%12
			if prev:
				var normal = (points[i]-prev[i]).cross(prev[j]-prev[i]).normalized()
				quad(st,prev[i],prev[j],points[j],points[i],normal)
			if row==rings[-1] or not prev:
				for v in [Vector3(0,y,(f+r)/2),points[i],points[j]] if prev else [Vector3(0,y,(f+r)/2),points[j],points[i]]:
					st.set_normal(Vector3.UP if prev else Vector3.DOWN)
					st.add_vertex(v)
		prev = points
	st.index()
	return add(parent,st.commit(),Vector3.ZERO,mat)

static func batch(parent):
	var buckets = {}
	for child in parent.get_children():
		if not child is MeshInstance3D or child.has_meta("keep"): continue
		var mat = child.material_override
		if not buckets.has(mat): buckets[mat] = []
		buckets[mat].append(child)
	for mat in buckets:
		if buckets[mat].size()<2: continue
		var st = SurfaceTool.new()
		for n in buckets[mat]:
			st.append_from(n.mesh,0,n.transform)
			n.free()
		add(parent,st.commit(),Vector3.ZERO,mat)

static func label3(parent,txt,pos,size,rot,color="#ffffff"):
	var l = Label3D.new()
	l.font = preload("res://assets/russo.ttf")
	l.text = txt
	l.position = pos
	l.pixel_size = size/64.0
	l.font_size = 64
	l.outline_size = 5
	l.outline_modulate = Color("#13243b")
	l.modulate = Color(color)
	l.rotation = rot
	l.double_sided = false
	parent.add_child(l)
	return l

static func decal(parent,tex,pos,size,rot):
	var s = Sprite3D.new()
	s.texture = tex
	s.position = pos
	s.rotation = rot
	s.pixel_size = size/maxf(tex.get_width(),tex.get_height())
	s.double_sided = false
	s.shaded = false
	parent.add_child(s)
	return s
