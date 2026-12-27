extends Node
# Static, local artwork. One cached render per design, shared by all roads.
const S=preload("shapes.gd")
const FONT=preload("res://assets/russo.ttf")
const BODY=preload("res://assets/nunito.ttf")
const PHOTO=preload("res://assets/prateek-dubey.jpg")
const MARK=preload("res://assets/progressive-prateek.png")
const TITLES=["GhostKeys","VAOS","SMART","Progressive","LinkedIn","Rasiktube"]
const NOTES=["Type across devices","Video analytics","Social media analytics","Prateek","Prateek Dubey","Videos"]
const COLORS=["#80f5be","#56dcff","#ffc851","#00d1ff","#b6ecff","#ffb6a5"]
const BACKS=["#103831","#10235b","#35235b","#07132c","#075399","#66132f"]
var faces={}
var gallery=[]
var selected=[]
var directory=""
var enabled=[]
var images={}

func refresh(profile):
	directory=profile.file.get_base_dir().path_join("Posters")
	if not profile.data.has("posters"): profile.data.posters=[]
	enabled=profile.data.posters
	gallery.clear()
	selected.clear()
	images.clear()
	for key in faces.keys():
		if key is String: faces.erase(key)
	for id in TITLES.size():
		if enabled.has(id): selected.append(id)
	for index in 10:
		var name="poster-%02d.jpg"%index
		var path=directory.path_join(name)
		if not FileAccess.file_exists(path): continue
		var img=Image.load_from_file(path)
		if img and not img.is_empty():
			img.generate_mipmaps()
			images[name]=ImageTexture.create_from_image(img)
			gallery.append(name)
			selected.append(name)

func import_picture(source):
	if gallery.size()>=10: return "The folder is full"
	var f=FileAccess.open(source,FileAccess.READ)
	if not f or f.get_length()>10*1024*1024 or source.get_extension().to_lower() not in ["jpg","jpeg","webp","png"]: return "Choose a JPG, PNG or WebP under 10 MB"
	var img=Image.load_from_file(source)
	if not img or img.is_empty() or maxi(img.get_width(),img.get_height())>8192: return "Picture could not be opened"
	var ratio=minf(1.0,1200.0/maxi(img.get_width(),img.get_height()))
	if ratio<1: img.resize(maxi(1,roundi(img.get_width()*ratio)),maxi(1,roundi(img.get_height()*ratio)),Image.INTERPOLATE_LANCZOS)
	if DirAccess.make_dir_recursive_absolute(directory)!=OK: return "Folder is read-only"
	for i in 10:
		var name="poster-%02d.jpg"%i
		var path=directory.path_join(name)
		if FileAccess.file_exists(path): continue
		if img.save_jpg(path+".tmp",0.92)!=OK or DirAccess.rename_absolute(path+".tmp",path)!=OK: return "Could not save the poster"
		gallery.append(name)
		return ""
	return "The folder is full"

class Artwork extends Node2D:
	var id
	var poster
	func words(value,x,y,px,width,color,font):
		var size=mini(px,floori(width*100.0/font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,100).x))
		draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
	func _draw():
		var ink=Color(COLORS[id])
		var navy=Color(BACKS[id])
		var w=480 if poster else 1000
		var h=640 if poster else 400
		draw_rect(Rect2(0,0,w,h),navy)
		for j in 8:
			var x=w-309+j*56
			draw_line(Vector2(x,0),Vector2(x-280,h),Color(ink,0.075),23)
		draw_rect(Rect2(0,h-14,w,14),ink)
		var photo=id==4 or id==3
		if photo:
			var loc=Rect2(120,28,240,320) if poster else Rect2(700,0,300,400)
			draw_rect(loc.grow(6),ink)
			draw_texture_rect(PHOTO,loc,false)
		if id==3:
			draw_texture_rect(MARK,Rect2(27,353,44,51) if poster else Rect2(44,44,76,88),false)
		elif id<3 or id==5:
			var origin=Vector2(240,182) if poster else Vector2(807,190)
			draw_circle(origin,134,Color(ink,0.12))
			if id==5:
				draw_colored_polygon(PackedVector2Array([origin+Vector2(-43,-76),origin+Vector2(78,0),origin+Vector2(-43,76)]),ink)
			elif id==0:
				draw_rect(Rect2(origin-Vector2(103,62),Vector2(206,124)),ink,false,9)
				for row in 2:
					for col in 6:
						draw_rect(Rect2(origin+Vector2(-84+29*col,-41+31*row),Vector2(22,21)),ink)
				draw_line(origin+Vector2(-48,38),origin+Vector2(48,38),ink,16)
			elif id==1:
				for j in 4:
					var arm=Vector2.RIGHT.rotated(j*PI/2)
					var corner=origin+(arm+arm.orthogonal())*86
					draw_line(corner,corner-arm*52,ink,12)
					draw_line(corner,corner-arm.orthogonal()*52,ink,12)
				draw_circle(origin,45,ink,false,10)
				draw_circle(origin,20,Color.WHITE)
			else:
				var points=[Vector2(-96,52),Vector2(-36,-25),Vector2(24,15),Vector2(91,-75)]
				for j in 4:
					if j: draw_line(origin+points[j-1],origin+points[j],ink,10)
					draw_circle(origin+points[j],17,Color.WHITE)
		var x=27 if poster else 45
		var room=425 if poster else 619
		var top=475 if poster else 218
		if id!=3:
			words("PRATEEK DUBEY" if id!=4 else "CONNECT ON",x,396 if poster else 83,29,room,ink,FONT)
		words(TITLES[id],x,top,93 if poster else 119,room,Color.WHITE,FONT)
		words(NOTES[id],x,top+89,67 if id in [3,4] else 56,room,ink,FONT if id in [3,4] else BODY)

func material(id,poster):
	if id is String:
		var tag=id+str(poster)
		if faces.has(tag): return faces[tag]
		var picture=StandardMaterial3D.new()
		picture.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		picture.albedo_texture=images[id]
		faces[tag]=picture
		return picture
	var key=id+(TITLES.size() if poster else 0)
	if faces.has(key): return faces[key]
	var vp=SubViewport.new()
	vp.size=Vector2i(480,640) if poster else Vector2i(1000,400)
	vp.disable_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(vp)
	var art=Artwork.new()
	art.id=id
	art.poster=poster
	vp.add_child(art)
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=vp.get_texture()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(0.85,0.85,0.85)
	faces[key]=mat
	return mat

# Recycled sections keep their sign geometry. Rotate the large and small
# signs independently so an even number of choices gets both formats.
func road_slot(index):
	var offset=ceili(selected.size()/2.0) if posmod(index,4)==3 else 0
	return floori(index/4.0)+offset

func set_art(face,slot,poster):
	var id=selected[posmod(slot,selected.size())]
	var mat=material(id,poster)
	if face.material_override==mat: return
	var dims=sign_size(poster)
	if id is String:
		var size=images[id].get_size()
		dims=size*minf(dims.x/size.x,dims.y/size.y)
	face.scale=Vector3(dims.x,dims.y,1)
	face.material_override=mat

func sign_size(poster):
	return Vector2(1.95,2.6) if poster else Vector2(5.9,2.36)

func place(chunk,route,index,slot):
	if selected.is_empty(): return null
	var poster=index%4==3
	var side=-1 if index in [1,7,9,15,17] else 1
	if route==3 and index in [3,13]: side=-1
	var p=Node3D.new()
	p.name="Poster" if poster else "Hoarding"
	chunk.add_child(p)
	p.position=Vector3(side*(9.28 if poster else 11.1),0,5.65)
	p.rotation.y=-side*(0.68 if poster else 0.47)
	var dims=sign_size(poster)
	var centre=Vector3.UP*(2.36 if poster else 3.68)
	var metal=S.paint("#273849",0.37,0.57)
	S.box(p,centre,Vector3(dims.x+0.13,dims.y+0.13,0.15),metal)
	for offset in ([0.0] if poster else [-1.82,1.82]):
		S.box(p,Vector3(offset,centre.y*0.46,0),Vector3(0.14,centre.y,0.14),metal)
	S.batch(p)
	# Both sides share a draw call. Keep them clear of the backing even
	# with a lower-precision depth buffer on mobile.
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE
	var sides=SurfaceTool.new()
	for sign_z in [-1,1]:
		var rot=Basis(Vector3.UP,PI if sign_z<0 else 0.)
		sides.append_from(quad,0,Transform3D(rot,Vector3.BACK*sign_z*.1))
	var face=MeshInstance3D.new()
	face.mesh=sides.commit()
	face.position=centre
	p.add_child(face)
	set_art(face,slot,poster)
	return face
