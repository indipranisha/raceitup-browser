extends RefCounted
# The four live meshes double as the cast. No physics, race clock, traffic
# generation, player record or random stream advances during these shots.
const Run=preload("run.gd")
const LENGTH=6.4
const CUTS=[0.,1.12,2.40,3.28,4.24,5.,LENGTH]
const STILL_LENGTH=1.65
var elapsed=0.
var cars=[]
var stops=[]
var rolls=[]
var clouds=[]
var cut=-1
var shade
var caption
var rim
var day
var road
var chase
var pools=PackedVector4Array()
var cues=[]
var pack_motor
var liner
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
	chase=w.cam.transform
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
	day=w.sun.light_energy>.4
	road=w.tour_view.road if r.tour else w.scenery.road
	# A low backlight picks up the tyre spray. Keep the track clock frozen.
	fill=OmniLight3D.new()
	fill.light_color=Color("#aadfff")
	fill.omni_range=9.
	fill.light_energy=1.32 if day else 1.9
	fill.light_specular=.5
	w.stage.add_child(fill)
	rim=OmniLight3D.new()
	rim.light_color=Color("#ff9a52") if day else Color("#fa5033")
	rim.omni_range=10.
	rim.light_energy=2.15
	rim.light_specular=.43
	w.stage.add_child(rim)
	if not reduced:
		g.sound.grid_mix=true
		g.sound.silence_motor()
		w.sky.set_shader_parameter("grid",true)
		w.env.ambient_light_color=Color("#a2bbda") if day else Color("#739ad0")
		w.env.ambient_light_energy=.38 if day else .29
		w.env.fog_light_color=Color("#c28666") if day else Color("#275276")
		w.env.fog_density=.009 if day else .017
		w.sun.rotation=Vector3(-.38,-.87,0)
		w.sun.light_color=Color("#ffbd80") if day else Color("#8ddaff")
		w.sun.light_energy=.67 if day else .44
		road.set_shader_parameter("grid",true)
		pools.resize(cars.size())
		# Close the visible gap behind the wheel during the macro shot.
		var hero=cars[0]
		if hero.model in [5,7,8]:
			var side=signf(r.x)
			var hub=hero.wheels[0 if side<0 else 2][0]
			liner=hero.S.cyl(hub,Vector3(-side*.22,.075,0.),hero.radius*1.19,.06,"#10121a",-1.,48,Vector3(0,0,PI/2))
		for car in cars:
			car.lacquer.set_shader_parameter("showroom",true)
		var puff=QuadMesh.new()
		for lane in Run.LANES.size():
			for j in (2 if w.quality.tier==1 else 5):
				var cloud=MeshInstance3D.new()
				cloud.mesh=puff
				cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var mat=ShaderMaterial.new()
				mat.shader=preload("grid_smoke.gdshader")
				mat.set_shader_parameter("seed",float(lane*13+j)*3.74)
				mat.set_shader_parameter("light_tint",Color("#ffd8ab") if day else Color("#8db8e6"))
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
		grade.set_shader_parameter("day",day)
		grade.set_shader_parameter("motion",r.opts.blur)
	ui.panel(0,0,1280,90,"#030509",0)
	ui.panel(0,630,1280,90,"#030509",0)
	caption=ui.place(Control.new(),0,0,1280,720)
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var label=ui.text(Run.MAPS[r.route].to_upper(),68,650,675,48,24,"#f6f6f5",0)
	var title_font=FontVariation.new()
	title_font.base_font=ui.FONT
	title_font.spacing_glyph=4
	label.add_theme_font_override("font",title_font)
	label.reparent(caption,false)
	for x in [40,50]:
		var slash=ui.panel(x,662,6,24,"#ff562e",0)
		slash.rotation=.29
		slash.reparent(caption,false)
	var lane=ui.text("GRID   %02d   /   04"%(g.field.grid.find(0)+1),784,651,293,46,17,"#b3bfcc",2,false)
	lane.add_theme_font_override("font",ui.control_font)
	lane.reparent(caption,false)
	ui.focus_first=ui.button("Skip",1105,646,138,56,g.end_intro,g.NAVY,"",20)
	ui.focus_first.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	shade=ui.panel(0,0,1280,720,"#030509",0)
	draw(g,0.)

func advance(g,dt):
	elapsed+=minf(dt,.1)
	if elapsed>=(STILL_LENGTH if reduced else LENGTH):
		g.end_intro()
		return
	draw(g,elapsed)

# Each driver brakes to a standstill on their original grid transform.
func remaining(lane,t):
	var arrival=4.24+.21*lane
	return (33.+lane*1.6)*pow(maxf(0.,1.-t/arrival),1.74)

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
	var shot=5 if reduced else clampi(CUTS.bsearch(t,false)-1,0,5)
	var phase=clampf(inverse_lerp(CUTS[shot],CUTS[shot+1],t),0.,1.)
	# Leave velocity on both sides of a cut. Only the crane comes to rest.
	var u=0. if reduced else lerpf(phase,smoothstep(0.,1.,phase),.4 if shot!=5 else 1.)
	if cut!=shot:
		cut=shot
		if not reduced: sound_cut(g,shot)
	if is_instance_valid(pack_motor): mix_pack(g.sound,t)
	var middle=Vector3.ZERO
	for lane in grid.size():
		var id=grid[lane]
		var remaining_m=0. if reduced else remaining(lane,t)
		var c=cars[id]
		c.transform=pose(g,id,remaining_m)
		c.roll(rolls[id]-remaining_m,0.)
		rolls[id]=remaining_m
		c.lights(true,remaining_m<6.)
		if not reduced:
			var nose=c.position-c.basis.z*c.length_z
			var tail=c.position+c.basis.z*c.length_z
			pools[id]=Vector4(nose.x,nose.z,tail.x,tail.z)
		middle+=c.position/grid.size()
	if not reduced:
		road.set_shader_parameter("lights_xz",pools)
		road.set_shader_parameter("braking",smoothstep(2.74,4.2,t))
	if liner: liner.visible=shot==0
	var camera=w.cam
	var hero=cars[0]
	var side=-1. if g.run.x<0. else 1.
	var forward=-hero.basis.z
	var right=hero.basis.x*side
	var up=hero.basis.y
	var l=hero.length_z
	var h=hero.height
	var aim=middle+up*.78
	var bank=0.
	match shot:
		0:
			# Glide along the outer wheel arch, tracking the actual hub.
			var wheel=hero.wheels[0 if side<0 else 2][0]
			var hub=hero.transform*wheel.position
			camera.position=hub+right*(1.04+.19*u)+forward*lerpf(-.48,1.29,u)+up*lerpf(-.09,.23,u)
			aim=hub+up*.09+forward*lerpf(-.285,.39,u)
			bank=side*lerpf(-.09,.03,u)
			camera.fov=lerpf(52.,44.,u)+30.*(hero.radius-.35)
		1:
			# Follow the nose as the camera car pulls away in the next lane.
			camera.position=hero.position+forward*(l+lerpf(1.83,3.35,u)+.88*(h-1.3))+right*lerpf(2.23,1.12,u)+up*lerpf(maxf(.36,h*.31),.79,u)
			aim=hero.position+forward*(l-.69)-right*.36+up*h*.44
			camera.fov=lerpf(43.,34.,u)
			bank=.042*side*(1.-u)
		2:
			# Boom over the pack. The roll follows the diagonal of the road.
			camera.position=middle+up*(18.45+u*.1)-forward*lerpf(1.2,6.,u)+right*lerpf(-2.3,1.1,u)
			camera.fov=37.
			bank=side*lerpf(-.155,.10,u)
		3:
			# Asphalt-height telephoto push. Leave room for both outside cars.
			camera.position=middle+forward*lerpf(21.,13.1,u)+right*lerpf(2.1,-1.75,u)+up*lerpf(.93,.32,u)
			camera.fov=lerpf(25.,39.,u)
			aim=middle+up*.73
		4:
			# A match cut to the tail as the brakes bite.
			camera.position=hero.position-forward*(l+.76+u*.77)+right*lerpf(1.36,.92,u)+up*h*.6
			aim=hero.position-forward*(l-.18)+right*lerpf(.68,.42,u)+up*h*(.5 if hero.model!=6 else .66)
			camera.fov=39.
			if hero.model==6:
				camera.position=hero.position-forward*(l+1.7+u*.68)+right*lerpf(1.78,.6,u)+up*1.15
				aim=hero.position-forward*(l-.57)+up*.62
			bank=-side*.04
		5:
			var start=middle-forward*15.2+up*3.35+right*1.25
			camera.position=start.lerp(chase.origin,u)+up*(.77*sin(u*PI))
			camera.fov=lerpf(35.,64. if g.run.tour else 55.,u)
			camera.look_at(aim)
			camera.basis=camera.basis.slerp(chase.basis,u)
	if shot!=5:
		camera.look_at(aim,forward if shot==2 else Vector3.UP)
		camera.rotate_object_local(Vector3.BACK,bank)
	for beam in hero.beams: beam.visible=false
	if grade:
		grade.set_shader_parameter("travel",[1.,.63,.44,.24,.07,.0][shot])
		grade.set_shader_parameter("focus",[.72,.46,.08,.29,.55,.14][shot])
		grade.set_shader_parameter("exposure",(1.02 if day else 1.28) if shot==2 else 1.)
		grade.set_shader_parameter("clock",t)
	fill.position=camera.position.lerp(aim,.64)+up*2.+right*(1.3-u*2.)
	if shot==3 or shot==5: fill.position=middle+up*4.6
	if shot==2: fill.position=middle+up*3.9+right*lerpf(-2.,2.,u)
	rim.position=hero.position-right*1.55+up*2.4+forward*lerpf(-3.5,3.,u)
	if shot==0: rim.position=hero.position+right*2.+up*1.25+forward*lerpf(3.5,-.85,u)
	rim.visible=shot!=3 and shot!=5 and shot!=2
	for data in clouds:
		var cloud=data[0]
		var lane=data[1]
		var j=data[2]
		var id=grid[lane]
		var birth=2.45+lane*.21+j*.31
		var age=(t-birth)/1.53
		cloud.visible=age>=0. and age<1. and not (shot==4 and id==0)
		if not cloud.visible: continue
		var axle=pose(g,id,remaining(lane,birth))
		var hand=1. if j%2 else -1.
		cloud.position=axle*Vector3(hand*(.85+.72*age),.16+age*(.64+.11*j),cars[id].length_z*.68+age*1.6)
		cloud.basis=camera.basis*Basis.from_scale(Vector3(1.42+age*4.8,.85+age*2.74,1.))
		cloud.material_override.set_shader_parameter("age",age)
	var duration=STILL_LENGTH if reduced else LENGTH
	caption.modulate.a=1. if reduced else smoothstep(.16,.67,t)
	shade.modulate.a=1.-smoothstep(0.,.22,t)+smoothstep(duration-.19,duration,t)

func cue(s,kind,pitch,db):
	var voice=s.play(kind,pitch,db)
	if voice: cues.append(voice)

# Hold a second, approaching engine under the cuts. The foreground revs
# change car with the camera while this voice brakes with the pack.
func mix_pack(s,t):
	var model=cars[2].model
	var rpm=2250.+900.*smoothstep(0.,1.62,t)-1640.*smoothstep(1.62,4.65,t)+620.*smoothstep(4.65,5.47,t)
	var envelope=smoothstep(0.,.16,t)*(1.-smoothstep(5.69,LENGTH,t))
	var level=-20.+3.*smoothstep(1.,2.18,t)-3.*smoothstep(3.2,4.05,t)
	pack_motor.pitch_scale=s.recorded_pitch(model,rpm)
	pack_motor.volume_db=level+linear_to_db(maxf(.0001,envelope*s.prefs.sound/100.))

func sound_cut(g,shot):
	var s=g.sound
	match shot:
		0:
			s.growl(cars[0].model,CUTS[2])
			if not s.prefs.mute and s.prefs.sound:
				pack_motor=s.play("engine_"+s.MOTORS[cars[2].model]+"_exhaust",1.,-80.)
			cue(s,"shift",.64,-17.)
		1:
			cue(s,"wake",.64,-13.)
			cue(s,"bumper",.57,-21.)
		2:
			s.growl(cars[1].model,CUTS[5]-CUTS[2])
			cue(s,"wake",1.22,-16.)
		3:
			cue(s,"wake",.49,-17.)
			cue(s,"tire",.77,-21.)
		4:
			cue(s,"shift",.77,-17.)
			cue(s,"bumper",.52,-19.)
		5:
			s.growl(cars[0].model,LENGTH-CUTS[5])
			cue(s,"wake",.53,-17.)

func finish(g):
	for i in cars.size():
		cars[i].transform=stops[i]
		cars[i].roll(rolls[i],0.)
	for data in clouds: data[0].free()
	for item in upgrades:
		item[0].free()
		for part in item[1]: part.visible=true
	if pilot: pilot.free()
	if liner: liner.free()
	for voice in cues+[pack_motor]:
		if is_instance_valid(voice):
			voice.stop()
			voice.queue_free()
	g.sound.grid_mix=false
	if not reduced:
		g.sound.silence_motor()
		g.world.sky.set_shader_parameter("grid",false)
		road.set_shader_parameter("grid",false)
		for car in cars: car.lacquer.set_shader_parameter("showroom",false)
		g.world.sky_tick=-1
	g.world.car.light_state=-1
	rim.free()
	fill.free()
	g.world.pickup_view.visible=true
	g.world.draw_race(g.run,g.drive_view,0.)
