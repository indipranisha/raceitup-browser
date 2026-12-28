extends RefCounted
const Tour=preload("tour.gd")
const Art=preload("pickup_view.gd")
const S=preload("shapes.gd")
const C=preload("coachwork.gd")
const GROUND=["grass_ground","grass_ground","gravel_concrete","coast_sand_01","coast_sand_01","grass_ground","snow_02","grass_ground","grass_ground","coast_sand_01"]
const PALETTE=["#f2d399","#cd7565","#afb0a4","#e5b858","#dfdccb","#e58453","#fdfbfa","#dfbba6","#8de1ce","#f79b77"]
const T=Tour.STEP
var sectors=[]
var details=[]
var stars=[]
var gate
var walls=[]
var street
var road
var rng=RandomNumberGenerator.new()
var sea
var blossom
var conifer
var cascade
var last_light=-1

func build(world,r):
	rng.seed=812
	blossom=world.scenery.branches.duplicate()
	blossom.set_shader_parameter("blossom",true)
	conifer=world.scenery.branches.duplicate()
	conifer.set_shader_parameter("snowy",true)
	conifer.set_shader_parameter("leaves",load("res://assets/nature/twig_diff.jpg"))
	conifer.set_shader_parameter("mask",load("res://assets/nature/twig_alpha.jpg"))
	world.sky.set_shader_parameter("panorama",load("res://assets/nature/ingwe_beach_sunny.hdr"))
	world.sky.set_shader_parameter("exposure",3.1)
	for id in 10:
		var m=ShaderMaterial.new()
		m.shader=preload("facade.gdshader")
		m.set_shader_parameter("plaster",load("res://assets/nature/grey_plaster.jpg"))
		m.set_shader_parameter("tower",id in [2,4])
		m.set_shader_parameter("finish",Color(PALETTE[id]).darkened(.19))
		walls.append(m)
	road=world.scenery.road.duplicate()
	road.set_shader_parameter("tour",true)
	street=world.group(world.stage)
	sea=world.scenery.sea
	var ocean=PlaneMesh.new()
	ocean.size=Vector2(2200,2200)
	S.add(street,ocean,Vector3.DOWN*1.35,sea)
	for i in 10: sector(world,i)
	if r.entrant>=0:
		# Close the radial turns. All drivers follow the same outer ring.
		for i in 10:
			close_link(world,(i+.5)*T)
			if i in Tour.PASSES: close_link(world,(i+Tour.PASS_OFFSET)*T)
	for p in r.tour.stars:
		var star=Art.piece(Art.STAR)
		street.add_child(star)
		star.position=Tour.point(p)+Vector3.UP*1.65
		stars.append(star)
	gate=world.group(street)
	for side in [-1,1]:
		S.cyl(gate,Vector3(5*side,2.8,0),.19,5.6,S.paint("#00dfad",.21,.16,.73))
	world.chequer(gate,Vector3(-4.97,5.9,0),25,2)
	S.batch(gate)

# Road ribbons follow both the bend and elevation. The two sides share
# vertices with the next span. UVs retain their distance in metres.
func ribbon(st,p,q,across_p,across_q,width,v,span):
	var edge1=Vector3(across_p.x,0,across_p.y)*width
	var edge2=Vector3(across_q.x,0,across_q.y)*width
	var points=[p-edge1,p+edge1,q+edge2,q-edge2]
	var uv=[Vector2(-width,v),Vector2(width,v),Vector2(width,v+span),Vector2(-width,v+span)]
	for j in [0,2,1,0,3,2]:
		st.set_normal(Vector3.UP)
		st.set_uv(uv[j])
		st.set_uv2(Vector2(1. if width<7. else 0.,0.))
		st.add_vertex(points[j])

func link_road(world,base,asphalt,bearing,scenic):
	var arm=Tour.radial(bearing)
	var across=Tour.facing(bearing)
	# A pair of gold star signs marks each link from either direction.
	for radius in [Tour.R-12,Tour.INNER+12]:
		var link=world.group(base)
		link.position=Tour.point(arm*radius+across*8)
		link.rotation.y=bearing
		S.cyl(link,Vector3.UP*1.4,.085,3.0,"#436466",-1,8)
		S.box(link,Vector3.UP*3.1,Vector3(2.0,2.0,.15),"#134f54")
		for i in 5:
			var angle=i*TAU/5
			C.line(link,Vector3(0,3.1,.13),Vector3(sin(angle)*.79,3.1+cos(angle)*.79,.13),.21,"#ef90ff" if scenic else "#ffbb12",5)
		S.batch(link)
	if scenic:
		for side in [-1,1]:
			for dist in [315.,353.,391.]:
				var p=Tour.point(arm*dist+across*side*7.2)
				S.cyl(base,p+Vector3.UP*1.0,.14,2.0,"#29455b",-1,8)
				S.cyl(base,p+Vector3.UP*2.1,.18,.24,world.lamp,-1,8)
	for n in 26:
		var d=Tour.INNER+6+n*4.65
		ribbon(asphalt,Tour.point(arm*d)+Vector3.UP*.028,Tour.point(arm*(d+4.65))+Vector3.UP*.028,across,across,6.1,Tour.R-d,-4.65)

func sector(world,id):
	var a=id*T
	var base=world.group(street)
	var detail=world.group(base)
	sectors.append(base)
	details.append(detail)
	var ground=world.scenery.surface(GROUND[id],1).duplicate()
	ground.albedo_color=Color(["#9cbc79","#8aba60","#91989f","#e5ad6d","#cfb598","#77af65","#dae9fc","#82b864","#75b054","#edc993"][id])
	ground.cull_mode=BaseMaterial3D.CULL_DISABLED
	ground.uv1_scale=Vector3.ONE*0.12
	var terrain=SurfaceTool.new()
	var asphalt=SurfaceTool.new()
	for st in [terrain,asphalt]: st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var div=48
	for j in div:
		var b=a+(float(j)/div-.5)*T
		var c=b+T/div
		var u=Tour.radial(b)
		var v=Tour.radial(c)
		for radius in [Tour.R,Tour.INNER]:
			var length=T*radius/div
			ribbon(asphalt,Tour.point(u*radius),Tour.point(v*radius),u,v,8.15,j*length,length)
		# Undulating dunes and hills beyond flat, forgiving shoulders.
		var rows=[234,265,285,306,337,368,396,420,442,474,510,556]
		for k in range(rows.size()-1):
			var coords=[]
			for j2 in [k,k+1]:
				for d in [u,v]:
					var p=d*rows[j2]
					var y=-0.085
					if j2==0: y-=3
					if j2 in [4,5]:
						var inland=absf(angle_difference(Tour.angle(p),Tour.connector(p)))
						y+=smoothstep(.05,.13,inland)*(1.0+sin(p.y*.08)*2.1+cos(p.x*.05)*2.8)
					if j2>=9:
						var f=smoothstep(442,556,rows[j2])
						y+=f*(-7.5 if id in [0,1,2,4,8,9] else 17+9*sin(p.x*.061)+7*sin(p.y*.045))
					coords.append(Tour.point(p)+Vector3.UP*y)
			for z in [0,1,3,0,3,2]:
				var pt=coords[z]
				terrain.set_uv(Vector2(pt.x,pt.z))
				terrain.add_vertex(pt)
		if id in [0,1,2,4,5,8] and j>2 and j<div-3:
			for side in [-1,1]:
				var t=(b+c)*.5
				if side<0 and absf(angle_difference(t,Tour.connector(Tour.radial(t))))<.035: continue
				var edge=Tour.R+side*10.6
				var p=Tour.point(Tour.radial(t)*edge)
				var length=(c-b)*edge
				var rot=Vector3(0,t,0)
				S.box(detail,p,Vector3(4.55,.29,length-.03),"#a8a399",rot)
				S.box(detail,p-Vector3.RIGHT.rotated(Vector3.UP,t)*side*2.21+Vector3.UP*.11,Vector3(.19,.16,length-.02),"#dcd6cc",rot)
				if j%7==3:
					for height in [.49,.85]:
						S.box(detail,p+Vector3.UP*height,Vector3(.56 if height<.5 else .11,.12 if height<.5 else .57,2.24),"#814a31",rot)
					for leg in [-1,1]:
						S.box(detail,p+Vector3(.0,.31,leg*.81).rotated(Vector3.UP,t),Vector3(.44,.42,.08),"#2c3640",rot)
		if j%4==1 and j>1 and j<div-2:
			for side in [-1,1]:
				if side<0 and absf(angle_difference(b,Tour.connector(u)))<.035: continue
				var p=Tour.point(u*(Tour.R+side*9.4))
				if id==1 and absf(b-a)<.068: continue
				if side==-1 and id in [0,5] and j<11: continue
				S.cyl(detail,p+Vector3.UP*2.85,.094,5.9,"#374054",-1,8)
				S.oval(detail,p+Vector3.UP*5.8,Vector3(.34,.24,.34),world.lamp)
				S.cyl(detail,p+Vector3.UP*6.12,.42,.31,"#28384a",.04,8)
	link_road(world,base,asphalt,a+.5*T,false)
	if id in Tour.PASSES: link_road(world,base,asphalt,a+Tour.PASS_OFFSET*T,true)
	terrain.generate_normals()
	S.add(base,terrain.commit(),Vector3.ZERO,ground).set_meta("keep",true)
	S.add(base,asphalt.commit(),Vector3.UP*.08,road)
	var site=load("res://assets/world/site%d.glb"%id).instantiate()
	base.add_child(site)
	site.position=Tour.point(Tour.centre(id))
	site.rotation.y=a+(-.64 if id!=8 else -1.12)
	site.scale=Vector3.ONE*[.65,.77,.73,.86,.62,.88,.95,.73,.74,1.0][id]
	if id in [6,7]:
		site.position+=Vector3.FORWARD.rotated(Vector3.UP,a)*92
	if id==1:
		var bridge=load("res://assets/world/site10.glb").instantiate()
		base.add_child(bridge)
		bridge.position=Tour.point(Tour.radial(a)*Tour.R)
		bridge.rotation.y=a
	if id in [2,8,9]: site.position.y+=.12
	if id==6: waterfall(world,base,a)
	for j in range(32):
		var b=a+(j/32.0-.5)*T
		var side=1 if j%2==0 else -1
		if absf(b-a)<.248 and side==signf(Tour.DISTANCES[id]): continue
		if side<0 and absf(angle_difference(b,Tour.connector(Tour.radial(b))))<.05: continue
		var p=Tour.point(Tour.radial(b)*(Tour.R+side*rng.randf_range(24.5,28.0)))
		if id in [0,1,2,4,5] and j%3!=0:
			town(world,detail,id,p,b)
		elif id==7:
			cherry(world,detail,p)
		elif id!=3 or j%5==0:
			world.tree(detail,p,Tour.BIOMES[id])
			if id==6: detail.get_child(-1).material_override=conifer
	for j in 18:
		var t=a+(.5-(j+.5)/18)*T*.87
		if absf(angle_difference(t,Tour.connector(Tour.radial(t))))<.04: continue
		var p=Tour.point(Tour.radial(t)*(Tour.R+(-14.5 if id in [7,9,4] else 14.5)))
		if id==7: cherry(world,detail,p)
		elif id in [0,1,5] and j%2==0: world.scenery.orchard(detail,p,rng,false)
		elif id==6:
			world.tree(detail,p,4)
			detail.get_child(-1).material_override=conifer
		elif id in [4,9] and j%3==0: world.tree(detail,p,0)
	for j in 14:
		var b=a+(.46-j/15.0)*T
		var p=Tour.point(Tour.radial(b)*(Tour.INNER-22))
		if id==6:
			world.tree(detail,p,4)
			detail.get_child(-1).material_override=conifer
		elif id==7: cherry(world,detail,p)
		elif j%3==0: town(world,detail,id,p,b)
		else: world.tree(detail,p,0 if id in [3,4,8,9] else 1)
	if id in [3,6,7]:
		for j in range(-6,7):
			var t=a+j*.021
			var p=Tour.point(Tour.radial(t)*Tour.INNER)
			var axis=Vector3(cos(t),0,-sin(t))
			for side in [-1,1]:
				S.box(base,p+side*axis*9+Vector3.UP*3.85,Vector3(.69,8,1.21),"#595148",Vector3(0,t,0))
				S.box(base,p+side*axis*7.5+Vector3.UP*6.85,Vector3(.37,.18,2),world.lamp,Vector3(0,t,0))
			S.box(base,p+Vector3.UP*7.8,Vector3(20,1.3,6.85),ground,Vector3(0,t,0))
	var marker=world.group(base)
	marker.position=Tour.point(Tour.radial(a-.222)*Tour.R)
	marker.rotation.y=a-.222
	S.box(marker,Vector3(11,3.8,0),Vector3(5.1,1.47,.18),"#135858")
	S.box(marker,Vector3(11,1.58,0),Vector3(.19,3.4,.19),"#bbbbbb")
	S.label3(marker,Tour.NAMES[id],Vector3(11,3.8,.11),.64,Vector3.ZERO)
	# Give each city a consecutive selection. Add a second sign only
	# when more designs are enabled than there are cities.
	var count=world.ads.selected.size()
	var cities=Tour.NAMES.size()
	for slot in range(id,maxi(count,cities) if count else 0,cities):
		var angle=a+(.18 if slot<cities else -.12)
		var board=world.group(detail)
		board.position=Tour.point(Tour.radial(angle)*Tour.R)
		board.rotation.y=angle
		world.ads.place(board,id,2*slot+1,slot)
	S.batch(detail)
	S.batch(base)

func waterfall(world,base,a):
	var p=Tour.point(Tour.radial(a)*(Tour.R+35))
	for i in range(-6,7):
		var q=p+Vector3(0,0,i*3.1).rotated(Vector3.UP,a)
		S.oval(base,q+Vector3.UP*6,Vector3(6,12+sin(i)*2.2,4),"#675f58")
	cascade=ShaderMaterial.new()
	cascade.shader=preload("falls.gdshader")
	S.box(base,p+Vector3.UP*8.6-Vector3.RIGHT.rotated(Vector3.UP,a)*6.2,Vector3(.9,18,12),cascade,Vector3(0,a,0))
	for i in 13:
		S.oval(base,p+Vector3(-7,.38,i-6).rotated(Vector3.UP,a),Vector3(2.1,1.2,1.3),"#c2e4ee")

func cherry(world,parent,p):
	world.scenery.orchard(parent,p,rng,false)
	parent.get_child(-1).material_override=blossom

func town(world,parent,id,p,a):
	var floors=rng.randi_range(10,25) if id in [2,4] else rng.randi_range(2,5)
	var h=floors*3.1
	var rot=Vector3(0,a,0)
	var stone=world.scenery.surface("grey_plaster",3)
	S.box(parent,p+Vector3.UP*(h*.5-.45),Vector3(10,h+.95,10),walls[id],rot)
	for k in range(0,floors,3 if floors>8 else 1):
		S.box(parent,p+Vector3.UP*(k*3.1+.04),Vector3(10.39,.22,10.39),stone,rot)
	if floors<=6:
		for side in [-1,1]:
			S.box(parent,p+Vector3(side*5.6,2.6,0).rotated(Vector3.UP,a),Vector3(1.24,.18,8.55),"#834034" if id in [0,5] else "#154946",rot)
			for j in [-3,0,3]:
				S.box(parent,p+Vector3(side*5.06,1.24,j).rotated(Vector3.UP,a),Vector3(.15,2.45,2.43),S.paint("#172836",.24,.36),rot)
	roof_trim(parent,p,h,a,id,floors)

func roof_trim(parent,p,h,a,id,floors):
	if floors<8:
		S.cyl(parent,p+Vector3.UP*(h+1.31),7.58,2.64,"#374054" if id in [0,1] else "#bc5332",3.21,4,Vector3(0,a+PI/4,0))
		S.box(parent,p+Vector3(2,h+2.57,1),Vector3(.69,2.31,.86),"#8a5945")
	else:
		for j in range(-4,5,2):
			S.box(parent,p+Vector3(0,h*.5,j).rotated(Vector3.UP,a),Vector3(10.28,h,.14),"#c1cacf",Vector3(0,a,0))
			S.box(parent,p+Vector3(j,h*.5,0).rotated(Vector3.UP,a),Vector3(.14,h,10.28),"#c1cacf",Vector3(0,a,0))

func close_link(world,a):
	var block=world.group(street)
	block.position=Tour.point(Tour.radial(a)*(Tour.R-8.4))
	block.rotation.y=a
	for j in range(-5,6):
		var z=j*1.25
		S.box(block,Vector3(0,.63,z),Vector3(.42,1.,1.25),"#ff6543" if j%2 else "#ffffff")
	for j in [-4,0,4]:
		S.box(block,Vector3(0,1.67,j),Vector3(.34,1.25,1.8),"#09152c")
		for sign_y in [-1,1]:
			S.box(block,Vector3(.2,1.67+.22*sign_y,j),Vector3(.1,.22,.85),"#ffe34b",Vector3(-sign_y*.6,0,0))
	S.batch(block)

func draw(r,tier):
	var tour=r.tour
	var hour=r.world/60.0
	if int(hour)!=last_light:
		last_light=int(hour)
		var night=1.0-smoothstep(4.,86.,hour)+smoothstep(303.,385.,hour)
		for m in walls: m.set_shader_parameter("night",night)
	for i in 10:
		var d=absf(angle_difference(Tour.angle(tour.pos),i*T))
		sectors[i].visible=d<1.47
		details[i].visible=d<(.69 if tier==1 else .99)
	for i in stars.size():
		var n=stars[i]
		n.visible=not tour.found.has(i) and tour.pos.distance_squared_to(tour.stars[i])<44000
		if n.visible:
			n.position.y=Tour.rise(tour.stars[i])+1.65+(0.0 if r.opts.reduced else .14*sin(r.world*.041+i))
	gate.position=Tour.point(Tour.gate(tour.next_gate))
	gate.rotation.y=(tour.next_gate+.12)*T
	gate.visible=r.entrant<0 and Tour.gate(tour.next_gate).distance_to(tour.pos)<196
