@tool
extends EditorScenePostImport
# Keep the Blender materials editable, but draw each wheel or pilot in one
# surface. Rebuild LODs after combining the original material slots.
func _post_import(scene):
	for node in scene.find_children("*","MeshInstance3D",true,false):
		var mesh=node.mesh
		var batch=SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		var start=0
		for surface in mesh.get_surface_count():
			var material=mesh.surface_get_material(surface)
			var arrays=mesh.surface_get_arrays(surface)
			var points=arrays[Mesh.ARRAY_VERTEX]
			var normals=arrays[Mesh.ARRAY_NORMAL]
			var indices=arrays[Mesh.ARRAY_INDEX]
			for i in points.size():
				batch.set_color(material.albedo_color)
				batch.set_uv(Vector2(material.roughness,material.metallic))
				batch.set_normal(normals[i])
				batch.add_vertex(points[i])
			if indices==null or indices.is_empty():
				for i in points.size(): batch.add_index(start+i)
			else:
				for index in indices: batch.add_index(start+index)
			start+=points.size()
		var builder=ImporterMesh.new()
		builder.add_surface(Mesh.PRIMITIVE_TRIANGLES,batch.commit_to_arrays())
		builder.generate_lods(60,25,[])
		node.mesh=builder.get_mesh()
		var paint=ShaderMaterial.new()
		paint.shader=preload("fittings.gdshader")
		node.mesh.surface_set_material(0,paint)
	return scene
