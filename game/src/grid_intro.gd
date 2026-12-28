extends RefCounted
# The four live meshes double as the cast. No physics, race clock, traffic
# generation, player record or random stream advances during these shots.
const Run=preload("run.gd")
const LENGTH=6.4
const CUTS=[0.,1.85,3.5,4.95]
var elapsed=0.
var cars=[]
var stops=[]
var rolls=[]
var clouds=[]
var cut=-1
var shade
var line
var fill
var grade
var upgrades=[]
var pilot
var reduced=false

func begin(g):
	var w=g.world
	var r=g.run
	reduced=r.opts.reduced
	w.draw_race(r,0,0.)
	w.mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	w.pickup_view.visible=false
	cars=[w.car]+w.others
	for car in cars:
		stops.append(car.transform)
		rolls.append(0.)
		car.lights(true,false)
	# Brief close shots use the garage wheel meshes. Restore the lightweight
	# traffic meshes for the race, including their distance-based culling.
	for rival in w.others:
		if rival.model==6:
			pilot=preload("res://assets/coachwork/single_seater.glb").instantiate()
			rival.add_child(pilot)
			pilot.position=Vector3(0,.734+rival.rest_height,.158)
		if w.quality.tier<2 or reduced: continue
		for wheel in rival.wheels:
			var spin=wheel[1]
			var old=spin.get_children()
			for part in old: part.visible=false
			var forged=rival.forged_wheel(signf(wheel[0].position.x))
			spin.add_child(forged)
			upgrades.append([forged,old])
	# One soft fill for the foreground. No shadows, environment changes or
	# screen reads. The existing road, sun and headlamps supply the key light.
	fill=OmniLight3D.new()
	fill.light_color=Color("#d5e5ff")
	fill.omni_range=11.
	fill.light_energy=1.7
	w.stage.add_child(fill)
	if not reduced:
		var puff=QuadMesh.new()
		for lane in Run.LANES.size():
			for j in (2 if w.quality.tier==1 else 5):
				var cloud=MeshInstance3D.new()
				cloud.mesh=puff
				cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var mat=ShaderMaterial.new()
				mat.shader=preload("grid_smoke.gdshader")
				mat.set_shader_parameter("seed",float(lane*13+j)*3.74)
				mat.set_shader_parameter("light_tint",Color("#e1e8f4") if w.sun.light_energy>.4 else Color("#8396af"))
				cloud.material_override=mat
				w.stage.add_child(cloud)
				clouds.append([cloud,lane,j])
	var ui=g.ui
	if w.quality.tier>1 and not reduced:
		var overlay=ColorRect.new()
		overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
		grade=ShaderMaterial.new()
		grade.shader=preload("grid_grade.gdshader")
		overlay.material=grade
		ui.place(overlay,0,0,1280,720)
	ui.panel(0,0,1280,57,"#04070c",0)
	ui.panel(0,653,1280,67,"#04070c",0)
	ui.panel(39,676,6,24,"#ff5237",1)
	ui.text(Run.MAPS[r.route].to_upper(),58,661,510,50,22,"#f3f6fa",0)
	ui.text("RACE AGAINST COMPUTER",39,6,420,45,17,"#c5d3e3",0)
	ui.text("LANE  %02d    /    04"%g.field.rank,891,6,347,45,17,"#ffe34b",2)
	line=ui.panel(0,650,1,3,"#ffe34b",0)
	ui.focus_first=ui.button("Skip",1080,660,165,52,g.end_intro,g.NAVY,"",20)
	shade=ui.panel(0,0,1280,720,"#02050b",0)
	draw(g,0.)

func advance(g,dt):
	elapsed+=minf(dt,.1)
	if elapsed>=(1.65 if reduced else LENGTH):
		g.end_intro()
		return
	draw(g,elapsed)

# Each driver brakes to a standstill on their original grid transform.
func remaining(lane,t):
	var arrival=3.04+.29*lane
	return 23.*pow(maxf(0.,1.-t/arrival),1.7)

func pose(g,id,behind):
	var r=g.field.cars[id]
	var w=g.world
	var station=r.distance-behind
	var target=stops[id]
	if behind<=0.: return target
	if r.tour:
		var a=station/Run.Tour.R
		var p=Run.Tour.radial(a)*(Run.Tour.R+r.x)
		target.origin+=Run.Tour.point(p)-Run.Tour.point(r.tour.pos)
		target.basis=Basis(Vector3.UP,-behind/Run.Tour.R)*target.basis
	else:
		target.origin+=w.point(station)-w.point(r.distance)
		target.basis=Basis.looking_at(w.tangent(station),Vector3.UP)
	return target

func draw(g,t):
	var w=g.world
	var grid=g.field.grid
	var shot=3 if reduced else (0 if t<CUTS[1] else (1 if t<CUTS[2] else (2 if t<CUTS[3] else 3)))
	var u=0. if reduced else smoothstep(CUTS[shot],CUTS[shot+1] if shot<3 else LENGTH,t)
	if cut!=shot:
		cut=shot
		if not reduced:
			g.sound.growl(cars[grid[0] if shot==1 else 0].model,1.46)
			if shot>0: g.sound.play("wake",1.08-shot*.07,-20.)
			if shot==1: g.sound.play("tire",.89,-23.)
	var middle=Vector3.ZERO
	for lane in grid.size():
		var id=grid[lane]
		var remaining_m=0. if reduced else remaining(lane,t)
		var c=cars[id]
		c.transform=pose(g,id,remaining_m)
		c.roll(rolls[id]-remaining_m,0.)
		rolls[id]=remaining_m
		c.lights(true,remaining_m<6.)
		middle+=c.position/grid.size()
	var camera=w.cam
	var hero=cars[0]
	var side=-1. if g.run.x<0. else 1.
	var forward=Vector3.FORWARD if g.run.tour else w.tangent(g.run.distance)
	var right=Vector3.RIGHT
	var aim=middle+Vector3.UP*.76
	match shot:
		0:
			# Low tracking shot, with all four grilles facing the lens.
			camera.position=middle+forward*(16.7-u*1.7)+right*lerpf(-2.2,1.4,u)+Vector3.UP*(1.62-u*.91)
			camera.fov=34.
		1:
			# Track the player's front corner along the open lane divider.
			var l=hero.length_z
			camera.position=hero.position+forward*(l+3.32-u*.89)+right*side*(1.38+.35*u)+Vector3.UP*(.52+.34*u)
			aim=hero.position+forward*(l-.64)+Vector3.UP*hero.height*.44
			camera.fov=40.
		2:
			camera.position=middle-forward*14.6+right*lerpf(4.,-1.8,u)+Vector3.UP*lerpf(1.35,3.15,u)
			camera.fov=36.
		3:
			var start=middle-forward*13.5+Vector3.UP*5.9
			var end=hero.position-forward*(7.12+hero.length_z-2.04)+Vector3.UP*2.65
			camera.position=start.lerp(end,u)
			aim=aim.lerp(hero.position+forward*7.+Vector3.UP*.45,u)
			camera.fov=lerpf(36.,55.,u)
	camera.look_at(aim)
	for beam in hero.beams: beam.visible=false
	if grade: grade.set_shader_parameter("travel",1.-smoothstep(.5,3.9,t))
	fill.position=aim+(camera.position-aim).normalized()*3.7+Vector3.UP*2.
	for data in clouds:
		var cloud=data[0]
		var lane=data[1]
		var j=data[2]
		var id=grid[lane]
		var birth=1.36+lane*.29+j*.36
		var age=(t-birth)/2.05
		cloud.visible=age>=0. and age<1.
		if not cloud.visible: continue
		var axle=pose(g,id,remaining(lane,birth))
		var hand=1. if j%2 else -1.
		cloud.position=axle*Vector3(hand*(.77+.57*age),.24+age*(.74+.17*j),cars[id].length_z*.68+age*1.6)
		cloud.basis=camera.basis*Basis.from_scale(Vector3(1.42+age*4.8,.85+age*2.74,1.))
		cloud.material_override.set_shader_parameter("age",age)
	var duration=1.65 if reduced else LENGTH
	line.size.x=1280.*t/duration
	shade.modulate.a=1.-smoothstep(0.,.36,t)+smoothstep(duration-.28,duration,t)

func finish(g):
	for i in cars.size():
		cars[i].transform=stops[i]
		cars[i].roll(rolls[i],0.)
	for data in clouds: data[0].free()
	for item in upgrades:
		item[0].free()
		for part in item[1]: part.visible=true
	if pilot: pilot.free()
	g.world.car.light_state=-1
	fill.free()
	g.world.pickup_view.visible=true
	g.world.draw_race(g.run,g.drive_view,0.)
