extends Node3D
const C=preload("coachwork.gd")
const Run=preload("run.gd")
const S=preload("shapes.gd")
var grips=[]
var wheel=Node3D.new()
var needles=[]
var display
var gear
var accent
var top
var spokes=[]
var mirror_mount
var finish
var dash
var revs=850.0
var leather=S.paint("#33343a",0.64,0.04).duplicate()
var obsidian=S.paint("#080b10",0.28,0.32)
var alloy=S.paint("#b0b6bf",0.23,0.78)
var active=false
var charge=[]
var shift_lamps=[]

func build(d):
	var model=[0,1,2,3,4,3,0,3,1][int(d.model)]
	leather.albedo_texture=load("res://assets/nature/leather_white.jpg")
	leather.uv1_triplanar=true
	leather.uv1_scale=Vector3.ONE*4.0
	var paint=Color(d.body).darkened(0.31)
	accent=S.paint(paint,0.24,0.42)
	finish=S.paint(["#333940","#725d48","#515457","#523629","#33454f"][model],0.34,0.36)
	if model in [1,3,4]:
		finish=finish.duplicate()
		finish.albedo_texture=load("res://assets/nature/rosewood_veneer_02.jpg")
		finish.albedo_color=Color(["#ad8974","#ac8869","#ad8974","#704231","#c9af92"][model])
		finish.uv1_triplanar=true
		finish.uv1_scale=Vector3.ONE*0.97
	var variant=int(d.model)
	var hue=["#63e5ff","#ffbb71","#f79454","#84bfff","#76fbaa","#ff5941","#baff64","#ffcb82","#73e1ff"][variant]
	leather.albedo_color=Color(["#262a31","#332b27","#303437","#282831","#363a42","#201f24","#191e23","#332925","#232935"][variant])
	var glow=S.paint(hue,0.26,0.04,0.86)
	# A restrained instrument fill illuminates hands and the wheel at night.
	var fill=OmniLight3D.new()
	fill.position=Vector3(-.16,-.12,-.29)
	fill.light_color=Color("#9ebde6")
	fill.light_energy=.18
	fill.omni_range=1.06
	fill.light_cull_mask=2
	add_child(fill)
	var pos=[-0.434,-0.41,-0.426,-0.46,-0.385][model]
	var vents=[3,2,2,4,3][model]
	# A-pillar covers and the top windscreen strip frame the clear viewing area.
	for side in ([] if d.model==6 else [-1,1]):
		var a=Vector3(1.46*side,-0.45,-1.1)
		var b=Vector3([1.04,1.09,1.06,0.98,1.12][model]*side,0.76,-1.1)
		C.line(self,a,b,0.072,leather,18)
		C.line(self,a-Vector3(0.067*side,0,0),b-Vector3(0.067*side,0,0),0.011,obsidian)
	if d.model==6:
		# Protective halo and a low, open cockpit.
		C.line(self,Vector3(0,-.29,-1.18),Vector3(0,.46,-1.12),.018,obsidian)
		for side in [-1,1]:
			C.line(self,Vector3(0,.46,-1.12),Vector3(side*1.37,.53,-.91),.049,obsidian)
	else: S.box(self,Vector3(0,0.69,-1.1),Vector3(2.53,0.14,0.07),leather)
	mirror_mount=S.box(self,Vector3(0,0.59,-1.06),Vector3(0.06,0.21,0.064),obsidian)
	mirror_mount.set_meta("keep",true)
	# Padded dash and passenger trim use real geometry so light moves across the cabin.
	C.loft(self,[[-0.82,1.79,-1.43,-0.68,0.18],[-0.55,1.77,-1.48,-0.71,0.17],[-0.474,1.73,-1.51,-0.78,0.15],[pos-0.006,1.65,-1.44,-1.01,0.14],[pos+0.014,1.59,-1.41,-1.21,0.08]],leather)
	S.box(self,Vector3(0,-0.479,-0.76),Vector3(2.3,0.087,0.029),finish)
	S.box(self,Vector3(0,-0.433,-0.767),Vector3(2.32,0.008,0.024),alloy)
	S.box(self,Vector3(0,-0.442,-0.748),Vector3(2.32,0.004,0.01),glow)
	for side in [-1,1]:
		var p0=Vector3(side*0.85,pos+0.021,-1.322)
		var p1=Vector3(side*0.11,pos+0.021,-1.339)
		C.line(self,p0,p1,0.009,obsidian)
		C.line(self,p0-Vector3(side*0.23,0,-0.014),p0+Vector3(0,0.012,-0.024),0.009,leather)
		for j in 33:
			var seam=Vector3(side*(0.011+j*0.032),-0.447,-0.758)
			S.box(self,seam,Vector3(0.019,0.002,0.003),"#b29d86")
	var instrument=Node3D.new()
	add_child(instrument)
	# The gauges sit above the rim, aligned to the steering column in screen space.
	instrument.position=Vector3(-.419,-.188,-.986)
	instrument.scale=Vector3(1.08,1.08,1)
	instrument.rotation.x=-.18
	if model in [1,2,4]:
		var width=[0.0,0.288,0.31,0.0,0.27][model]
		C.loft(instrument,[[-0.12,width,-0.163,0.08,0.035],[0.082,width,-0.15,0.06,0.03],[0.124,width-0.039,-0.128,0.041,0.022]],leather)
		S.box(instrument,Vector3(0,0,0.064),Vector3(width*1.85,0.203,0.019),obsidian)
		S.box(instrument,Vector3(0,0.105,0.068),Vector3(width*1.72,0.006,0.012),alloy)
	else:
		S.oval(instrument,Vector3(0,-0.042,-0.086),Vector3(0.303,0.19,0.136),leather)
	for j in 2:
		var spread=[0.108,0.116,0.126,0.098,0.115][model]
		var center=Vector3(spread*(2*j-1),0,0.086 if model in [1,2,4] else 0.059)
		var rad=[0.094,0.101,0.092,0.086,0.103][model]
		S.cyl(instrument,center,rad+0.009,0.075,obsidian,-1,48,Vector3(PI/2,0,0))
		center.z+=0.042
		C.ring(instrument,center+Vector3.FORWARD*.004,rad+.004,rad+.009,obsidian,Vector3(PI/2,0,0))
		C.ring(instrument,center,rad-.003,rad+.004,alloy,Vector3(PI/2,0,0))
		# Bake the etched scales into one mipmapped face per instrument.
		# The pointer and its counterweight sit on a separate rotating spindle.
		var face=StandardMaterial3D.new()
		face.albedo_texture=preload("res://assets/speedometer.png") if j==0 else preload("res://assets/tachometer.png")
		face.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		face.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		face.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var plate=QuadMesh.new()
		plate.size=Vector2.ONE*(rad-.002)*2
		S.add(instrument,plate,center+Vector3.BACK*.001,face)
		var needle=Node3D.new()
		instrument.add_child(needle)
		needle.position=center+Vector3.BACK*.005
		S.cyl(needle,Vector3.UP*rad*.35,.004,rad*1.07,S.paint("#ff381b",.24,.05,1.3),.0006,8)
		S.box(needle,Vector3(0,rad*.35,.002),Vector3(.0013,rad*.86,.001),S.paint("#ffcc95",.2,0,1.2))
		S.cyl(needle,Vector3.BACK*.003,.0115,.008,alloy,-1,32,Vector3(PI/2,0,0))
		S.cyl(needle,Vector3.BACK*.008,.008,.003,obsidian,-1,32,Vector3(PI/2,0,0))
		needles.append(needle)
	S.batch(instrument)
	for i in vents:
		var vx=0.23+0.66*(i+0.5)/vents
		var vent=Vector3(vx,pos-0.017,-0.888)
		if model in [0,3]:
			S.cyl(self,vent,0.067,0.074,obsidian,-1,28,Vector3(PI/2,0,0))
			C.ring(self,vent+Vector3.BACK*0.04,0.059,0.067,alloy,Vector3(PI/2,0,0))
		else:
			S.box(self,vent,Vector3(0.21,0.105,0.074),obsidian)
		S.box(self,vent+Vector3.BACK*.05,Vector3(.032,.012,.011),alloy)
		for j in 5:
			var width=0.094 if model in [0,3] else 0.19
			S.box(self,vent+Vector3(0,0.016*(j-2),0.041),Vector3(width,0.004,0.008),finish)
	# Cluster and console positions follow each vehicle's cowl and ride height.
	var p=Vector3(.096,-.277,-.84)
	S.box(self,p+Vector3(0,-.07,-.072),Vector3(.281,.296,.144),leather)
	S.box(self,p,Vector3(0.266,0.161,0.04),alloy)
	S.box(self,p+Vector3.BACK*0.007,Vector3(0.254,0.151,0.041),obsidian)
	display=S.label3(self,"0",p+Vector3(-0.04,0.025,0.036),0.060,Vector3.ZERO)
	gear=S.label3(self,"D",p+Vector3(0.079,0.025,0.036),0.053,Vector3.ZERO,"#74f6ca")
	S.box(self,p+Vector3(.04,.021,.029),Vector3(.002,.054,.001),alloy)
	S.label3(self,["SPORT","TRAIL","4 × 4","TOURING","TRANSIT","GT","FORMULA","SCALA","CRETA"][int(d.model)]+"    •    km/h",p+Vector3(0,-0.023,0.036),0.014,Vector3.ZERO,"#a4b2c5")
	for i in 10:
		var bar=S.box(self,p+Vector3((i-4.5)*0.021,-0.052,0.026),Vector3(0.017,0.007,0.004),glow)
		bar.set_meta("keep",true)
		charge.append(bar)
	# Recessed twin knurled climate dials and a brushed centre fascia.
	var console=p+Vector3(0,-.103,.008)
	S.box(self,console,Vector3(.263,.052,.024),finish)
	for side in [-1,1]:
		var dial=console+Vector3(.104*side,0,.018)
		S.cyl(self,dial,.022,.026,obsidian,-1,32,Vector3(PI/2,0,0))
		C.ring(self,dial+Vector3.BACK*.013,.018,.021,alloy,Vector3(PI/2,0,0))
		for j in 18:
			var a=j*TAU/18
			S.box(self,dial+Vector3(sin(a)*.021,cos(a)*.021,.008),Vector3(.001,.002,.012),alloy,Vector3(0,0,-a))
		S.box(self,dial+Vector3(.004,.012,.014),Vector3(.002,.006,.002),glow)
	for j in 5:
		var key=console+Vector3((j-2)*.029,0,.016)
		S.box(self,key,Vector3(.026,.025,.01),obsidian)
		S.box(self,key+Vector3.BACK*.006,Vector3(.012,.002,.001),glow if j!=2 else "#ee3322")
	if model==2:
		for side in [-1,1]:
			var foot=p+Vector3(side*0.151,0,0.03)
			C.line(self,foot-Vector3.UP*0.081,foot+Vector3.UP*0.081,0.012,alloy,14)
			for sign_y in [-1,1]:
				S.cyl(self,foot+Vector3.UP*sign_y*0.073,0.014,0.032,obsidian,-1,16,Vector3(PI/2,0,0))
	if model==3:
		for k in 12:
			S.box(self,Vector3(0.26+0.045*k,pos+0.091,-0.986),Vector3(0.038,0.003,0.006),alloy)
	add_child(wheel)
	wheel.position=Vector3(-.266,-.358,-.586)
	wheel.rotation.x=-.39
	var radius=[.159,.17,.176,.163,.181,.157,.149,.164,.169][variant]
	# Contrasting stitched dash seam, milled door releases and a strip of
	# shift lamps. Bake static hardware with the rest of the cockpit.
	for side in [-1,1]:
		var centre=Vector3(side*.755,-.366,-.818)
		S.box(self,centre,Vector3(.205,.057,.047),obsidian,Vector3(0,side*.26,0))
		S.box(self,centre+Vector3(0,.003,.028),Vector3(.158,.012,.012),alloy,Vector3(0,side*.26,0))
	for j in 94:
		S.box(self,Vector3((j-47)*.018,-.456,-.743),Vector3(.011,.0017,.001),accent)
	if variant in [5,6,8]:
		for side in [-1,1]:
			S.box(wheel,Vector3(side*.118,.031,-.026),Vector3(.032,.093,.012),alloy,Vector3(0,0,side*.18))
		for j in 9:
			var lamp=S.box(wheel,Vector3((j-4)*.012,.044,.032),Vector3(.008,.004,.004),S.paint("#fd4931" if j>=7 else hue,.16,.15,1.35))
			lamp.set_meta("keep",true)
			shift_lamps.append(lamp)
	if variant in [7,8]:
		C.ring(wheel,Vector3.ZERO,radius+.018,radius+.020,finish,Vector3(PI/2,0,0))
	C.ring(wheel,Vector3.ZERO,radius-0.018,radius+0.018,leather,Vector3(PI/2,0,0))
	C.ring(wheel,Vector3.ZERO,radius-0.022,radius-0.018,alloy,Vector3(PI/2,0,0))
	for k in 72:
		var a=k*TAU/72.0
		var pos_k=Vector3(sin(a),cos(a),0)*(radius-0.012)
		S.box(wheel,pos_k+Vector3.BACK*0.014,Vector3(0.007,0.0013,0.0012),finish,Vector3(0,0,-a+0.24))
	S.box(wheel,Vector3(0,radius,0),Vector3(0.011,0.038,0.04),accent)
	for i in [-1,1]:
		S.box(wheel,Vector3(i*0.102,-0.004,0),Vector3(0.12,0.041,0.021),alloy,Vector3(0,0,0.12*i))
		S.box(wheel,Vector3(i*0.103,0,0.008),Vector3(0.098,0.03,0.019),obsidian)
		for j in 3: S.box(wheel,Vector3(i*(0.084+j*0.018),0,0.019),Vector3(0.007,0.002,0.003),glow)
	S.box(wheel,Vector3(0,-0.102,0),Vector3(0.046,0.11,0.025),alloy)
	S.oval(wheel,Vector3.ZERO,Vector3(0.087,0.068,0.037),leather)
	C.ring(wheel,Vector3(0,0,0.036),0.024,0.027,alloy,Vector3(PI/2,0,0))
	S.decal(wheel,preload("car.gd").BRAND_LOGO,Vector3.BACK*0.039,0.039,Vector3.ZERO)
	for side in [-1,1]:
		var stem=wheel.position+Vector3(0.178*side,-0.038,-0.128)
		C.line(self,stem,stem-Vector3(0.198*side,0.026,0.055),0.011,leather)
		C.line(self,stem,stem+Vector3(0.063*side,0.01,0.0),0.018,obsidian)
		for j in [0,1,2]:
			C.line(self,stem+Vector3(side*0.009*j,0,0),stem+Vector3(side*(0.009*j+0.002),0,0),0.0184,alloy)
	S.batch(wheel)
	for side in [-1,1]: build_grip(side,radius)
	S.batch(self)
	isolate(self)

# Place hands in wheel space so that the gloves stay on the rim even at full lock.
# Sleeves pivot independently and extend out of view towards the driver's shoulders.
func build_grip(side,radius):
	var hand=Node3D.new()
	wheel.add_child(hand)
	hand.position=Vector3(side*.953,.303,0)*radius
	hand.rotation.z=-side*.31
	var textile=S.paint("#202631",.72,0,.16)
	var pad=S.paint("#383f4e",.58,0,.15)
	var ivory=S.paint("#e8e9de",.46,.04,.32)
	var red=S.paint("#de351c",.42,.06,.29)
	S.oval(hand,Vector3(.013*side,-.006,.011),Vector3(.036,.052,.031),textile)
	for i in 4:
		var y=.031-i*.019
		var finger=Vector3(side*.008,y,.012)
		S.oval(hand,finger,Vector3(.033,.011,.021),pad)
		S.oval(hand,finger-Vector3(side*.022,0,.015),Vector3(.012,.01,.024),textile)
		C.line(hand,finger+Vector3(side*.021,0,.013),finger+Vector3(side*.005,0,.02),.0016,ivory)
	var thumb=S.oval(hand,Vector3(-side*.018,.003,.029),Vector3(.016,.032,.015),textile)
	thumb.rotation.z=-side*.54
	S.oval(hand,Vector3(.022*side,-.018,.035),Vector3(.026,.035,.012),red)
	for i in 2:
		C.line(hand,Vector3(side*.002,-.011-i*.009,.047),Vector3(side*.031,-.002-i*.009,.046),.0023,ivory)
	S.batch(hand)
	var sleeve=Node3D.new()
	add_child(sleeve)
	S.cyl(sleeve,Vector3(0,.5,0),.036,1,textile,.067,20)
	for r in [[.065,.10,red],[.128,.029,ivory],[.163,.03,pad],[.197,.018,ivory]]:
		S.cyl(sleeve,Vector3(0,r[0],0),.043,r[1],r[2],.044,20)
	S.batch(sleeve)
	grips.append([hand,sleeve,side])
	update_grips()

func update_grips():
	for grip in grips:
		var start=wheel.transform*grip[0].position+Vector3(grip[2]*.019,-.03,.017)
		var toward=Vector3(-.266+grip[2]*.264,-.55,-.318)-start
		grip[1].transform=Transform3D(Basis(Quaternion(Vector3.UP,toward.normalized())) * Basis.from_scale(Vector3(1,toward.length(),1)),start)

static func isolate(node):
	for obj in node.get_children():
		if obj is GeometryInstance3D:
			obj.layers=2
			obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		isolate(obj)

func drive(r,dt):
	for i in charge.size(): charge[i].visible=r.fuel>i*600
	mirror_mount.visible=r.opts.mirror
	var lock_angle=-r.steer*.75
	wheel.rotation.z=lerpf(wheel.rotation.z,lock_angle,1.-exp(-dt*26.)) if dt>0 and not r.opts.reduced else lock_angle
	for j in shift_lamps.size(): shift_lamps[j].visible=r.rpm>2200+j*580
	update_grips()
	var speed=absf(r.speed)
	revs=lerpf(revs,r.rpm,1.0-exp(-dt*16.0)) if dt>0 else r.rpm
	needles[0].rotation.z=deg_to_rad(135.0-270.0*speed/Run.FULL_SPEED)
	needles[1].rotation.z=deg_to_rad(135.0-270.0*revs/8000.0)
	display.text=str(roundi(speed))
	gear.text=r.gear_label()
	gear.modulate=Color("#ffcb61") if r.shift_ticks else Color("#74f6ca")

# Reuse the same mesh and panel artwork for the first-person bonnet view.
static func bonnet(parent,car):
	var hood=Node3D.new()
	parent.add_child(hood)
	if car.model==4:
		# The short, steep van nose ends in a painted sill below the glass.
		var color=car.lacquer.get_shader_parameter("paint")[11]
		var metal=S.paint(Color(color.x,color.y,color.z),0.23,0.42)
		C.loft(hood,[[-0.405,1.05,-0.76,-0.19,0.17],[-0.317,1.04,-0.78,-0.19,0.17],
			[-0.295,1.03,-0.73,-0.19,0.18],[-0.283,1.00,-0.56,-0.19,0.18]],metal)
		C.loft(hood,[[-0.302,0.99,-0.57,-0.18,0.12],[-0.276,0.98,-0.555,-0.18,0.14],
			[-0.269,0.955,-0.52,-0.18,0.14]],S.paint("#171e29",0.48))
		for side in [-1,1]:
			C.line(hood,Vector3(side*0.51,-0.283,-0.64),Vector3(side*0.51,-0.30,-0.66),0.016,S.paint("#171e29"))
		isolate(hood)
		return hood
	var shell=car.shell.duplicate()
	hood.add_child(shell)
	shell.material_override=car.lacquer.duplicate()
	shell.material_override.set_shader_parameter("artwork",car.lacquer.get_shader_parameter("artwork"))
	shell.material_override.set_shader_parameter("bonnet_view",true)
	var height=[0.328,0.382,0.48,0.321,0.339,.29,.26,.31,.34][car.model]
	hood.position=Vector3(0,-car.hood-height,car.length_z*0.435)
	isolate(hood)
	return hood
