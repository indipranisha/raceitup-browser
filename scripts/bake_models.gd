extends SceneTree
# Run with the Godot editor --path game --headless --script ../scripts/bake_models.gd.
# Source geometry stays outside res://. Ship only preprocessed meshes and LODs.
func _initialize():
	var src=ProjectSettings.globalize_path("res://")+"../art/"
	for category in (["vehicles"] if "--cars" in OS.get_cmdline_user_args() else ["roadside","vehicles"]):
		var folder=src+("coachwork" if category=="vehicles" else category)+"/"
		for file in DirAccess.get_files_at(folder):
			if "--bespoke" in OS.get_cmdline_user_args() and file not in ["gt.glb","formula.glb","creta.glb","scala.glb"]: continue
			if "--road-only" in OS.get_cmdline_user_args() and file not in ["creta.glb","scala.glb"]: continue
			if file.get_extension() not in ["gltf","glb"]: continue
			var doc=GLTFDocument.new()
			var state=GLTFState.new()
			var err=doc.append_from_file(folder+file,state)
			if err!=OK:
				printerr("Load failed ",file," ",err)
				quit(1)
				return
			var tree=doc.generate_scene(state)
			var nodes=tree.find_children("*","MeshInstance3D",true,false)
			if nodes.size()!=1:
				printerr("Expected one mesh in ",file)
				tree.free()
				quit(1)
				return
			var obj=nodes[0]
			var target="res://assets/"+category+"/"+file.get_basename()+".res"
			var builder=ImporterMesh.new()
			for surface in obj.mesh.get_surface_count():
				builder.add_surface(Mesh.PRIMITIVE_TRIANGLES,obj.mesh.surface_get_arrays(surface))
			builder.generate_lods(60,25,[])
			var mesh=builder.get_mesh()
			# Roadside props preserve their authored origin. Cars are fitted at runtime.
			if category=="roadside":
				mesh.set_meta("placement",obj.transform)
			print(target," ",mesh.get_aabb())
			err=ResourceSaver.save(mesh,target,ResourceSaver.FLAG_COMPRESS)
			tree.free()
			if err!=OK:
				printerr("Save failed ",file," ",err)
				quit(1)
				return
	quit()
