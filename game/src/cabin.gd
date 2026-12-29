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
var open_cockpit=false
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

# A turned-over rim with a shallow bevel around the face of the display.
# Build in the crash pad's local coordinates so static pieces batch together.
func fascia(p,w,h,depth,radius,material):
	var shell=C.loft(self,[[-depth,w-.004,-h+.004,h-.004,radius],
		[-depth*.65,w,-h,h,radius],[-.003,w,-h,h,radius],
		[0,w-.003,-h+.003,h-.003,radius-.002]],material,7)
	shell.rotation.x=PI*.5
	shell.position=p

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
	open_cockpit=variant==6
	if variant in [5,6]:
		finish=ShaderMaterial.new()
		finish.shader=preload("carbon.gdshader")
	elif variant==8:
		finish=S.paint("#404959",.32,.56)
	elif model in [1,3,4]:
		finish.albedo_color=finish.albedo_color.darkened(.38)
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
	var pos=[-.252,-.235,-.246,-.268,-.226][model]
	var vents=[3,2,2,4,3][model]
	# A-pillar covers and the top windscreen strip frame the clear viewing area.
	for side in ([] if d.model==6 else [-1,1]):
		var a=Vector3(1.46*side,-0.45,-1.1)
		var b=Vector3([1.04,1.09,1.06,0.98,1.12][model]*side,0.76,-1.1)
		C.line(self,a,b,0.072,leather,18)
		C.line(self,a-Vector3(0.067*side,0,0),b-Vector3(0.067*side,0,0),0.011,obsidian)
	if d.model==6:
		# Protective halo and a low, open cockpit.
		C.line(self,Vector3(0,-.38,-1.18),Vector3(0,.46,-1.12),.018,obsidian)
		for side in [-1,1]:
			C.line(self,Vector3(0,.46,-1.12),Vector3(side*1.37,.53,-.91),.049,obsidian)
	else: S.box(self,Vector3(0,0.69,-1.1),Vector3(2.53,0.14,0.07),leather)
	mirror_mount=S.box(self,Vector3(0,0.641,-1.06),Vector3(0.068,0.102,0.067),obsidian)
	mirror_mount.set_meta("keep",true)
	# A continuous crash pad sweeps down into the centre stack. The front lip
	# sits behind the gauges and the return conceals the bases of the vents.
	C.loft(self,[[-.84,1.67,-1.47,-.65,.18],[-.53,1.63,-1.51,-.739,.18],
		[-.432,1.61,-1.52,-.809,.16],[-.367,1.58,-1.53,-.893,.152],
		[pos-.053,1.56,-1.52,-.903,.14],[pos-.022,1.53,-1.506,-.915,.132],
		[pos-.005,1.51,-1.492,-.955,.124],[pos+.011,1.49,-1.475,-1.11,.103],
		[pos+.019,1.44,-1.409,-1.26,.062]],leather,10)
	C.loft(self,[[-.443,1.49,-.866,-.773,.036],[-.397,1.53,-.924,-.816,.044],
		[-.382,1.52,-.938,-.842,.037]],finish)
	for row in [[-.385,-.84,.004,alloy],[-.397,-.815,.0017,glow],[-.444,-.77,.003,obsidian]]:
		C.line(self,Vector3(-1.34,row[0],row[1]),Vector3(1.34,row[0],row[1]),row[2],row[3])
	for side in [-1,1]:
		var p0=Vector3(side*1.01,pos+.025,-1.34)
		var p1=Vector3(side*.205,pos+.025,-1.34)
		if not open_cockpit:
			C.line(self,p0,p1,.008,obsidian)
			C.line(self,p0-Vector3(side*.33,0,-.014),p0+Vector3(0,.008,-.024),.009,leather)
		for j in 56:
			var seam=Vector3(side*(.011+j*.02),pos-.023,-.914)
			S.box(self,seam,Vector3(.012,.0016,.002),S.paint("#a49078",.65))
	# Rounded brow ties the twin instruments to the top pad.
	C.loft(self,[[-.421,.385,-1.29,-.857,.125],[-.265,.364,-1.273,-.891,.117],
		[-.171,.337,-1.229,-.918,.098],[-.104,.302,-1.174,-.932,.078],
		[-.077,.259,-1.141,-.946,.072],[-.063,.193,-1.109,-.968,.049]],
		leather,12).position.x=-.432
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
	if open_cockpit:
		# Single seaters carry a switch panel in place of passenger vents.
		C.loft(self,[[-.384,.309,-.94,-.834,.029],[-.274,.29,-.944,-.843,.043],
			[-.258,.27,-.936,-.877,.028]],finish).position.x=.552
		for i in 4:
			var hub=Vector3(.364+.121*i,-.32,-.847)
			var color=[accent,alloy,S.paint("#cd431c"),S.paint("#d2b842")][i]
			S.cyl(self,hub,.038,.053,obsidian,-1,28,Vector3(PI/2,0,0))
			C.ring(self,hub+Vector3.BACK*.025,.032,.036,color,Vector3(PI/2,0,0))
			S.cyl(self,hub+Vector3.BACK*.03,.018,.026,color,-1,12,Vector3(PI/2,0,0))
			for j in 9:
				var angle=j*PI*1.5/8.-PI*.75
				S.box(self,hub+Vector3(sin(angle)*.026,cos(angle)*.026,.028),Vector3(.002,.006,.003),alloy,Vector3(0,0,-angle))
	else:
		C.loft(self,[[-.387,.312,-.95,-.854,.036],[-.272,.304,-.95,-.855,.038],
			[-.252,.293,-.949,-.873,.038],[-.242,.264,-.946,-.914,.013]],leather).position.x=.552
	for i in (0 if open_cockpit else vents):
		var vx=.284+.512*(i+.5)/vents
		var vent=Vector3(vx,-.32,-.886)
		if model in [0,3]:
			S.cyl(self,vent,0.056,0.074,obsidian,-1,28,Vector3(PI/2,0,0))
			C.ring(self,vent+Vector3.BACK*0.04,0.048,0.056,alloy,Vector3(PI/2,0,0))
		else:
			fascia(vent+Vector3.BACK*.035,.249/vents,.05,.067,.017,alloy)
			fascia(vent+Vector3.BACK*.036,.249/vents-.004,.046,.012,.014,obsidian)
			for k in [-2,-1,0,1,2]:
				S.box(self,vent+Vector3(.077*k/vents,0,.038),Vector3(.002,.079,.004),leather)
		S.box(self,vent+Vector3.BACK*.05,Vector3(.032,.012,.011),alloy)
		for j in 5:
			var width=(.091-.009*abs(j-2)) if model in [0,3] else .498/vents-.027-.004*abs(j-2)
			S.box(self,vent+Vector3(0,0.015*(j-2),0.041),Vector3(width,.002,.011),S.paint("#30353d",.39,.47),Vector3(.32,0,0))
	# Cluster and console positions follow each vehicle's cowl and ride height.
	var p=Vector3(.096,-.277,-.84)
	C.loft(self,[[-.324,.176,-.197,.064,.053],[-.167,.16,-.192,.016,.034],
		[-.092,.152,-.19,.009,.024],[.06,.144,-.185,.007,.019],
		[.081,.14,-.163,.006,.017],[.089,.123,-.141,-.012,.026]],leather).position=p
	fascia(p+Vector3.BACK*.021,.14,.086,.044,.019,obsidian)
	fascia(p+Vector3.BACK*.024,.136,.082,.008,.016,alloy)
	fascia(p+Vector3.BACK*.025,.133,.079,.007,.014,S.paint("#050a11",.145,.22))
	# Perforated demister grilles and recessed ventilation slots.
	if not open_cockpit:
		for side in [-1,1]:
			for j in 4:
				var slot=Vector3(.863*side,pos+.018-j*.001,-1.204+j*.019)
				C.line(self,slot-Vector3.RIGHT*.128,slot+Vector3.RIGHT*.128,.0045,obsidian)
			for j in range(24):
				var point=Vector3(side*(.785+j*.009),pos-.036,-.902)
				C.line(self,point,point+Vector3(.002,-.018,.002),.0016,obsidian)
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
	add_child(wheel)
	wheel.position=Vector3(-.266,-.349,-.586)
	wheel.rotation.x=-.39
	var radius=[.159,.17,.176,.163,.181,.157,.149,.164,.169][variant]
	# Inset door tops and brushed pulls return around the ends of the dash.
	for side in [-1,1]:
		var wall=Node3D.new()
		add_child(wall)
		wall.position=Vector3(side*.966,-.399,-.823)
		wall.rotation.y=-side*.65
		C.loft(wall,[[-.35,.278,-.112,.091,.062],[.087,.265,-.112,.078,.061],
			[.116,.244,-.109,.051,.056],[.129,.204,-.103,-.026,.032]],finish if open_cockpit else leather)
		if not open_cockpit:
			C.loft(wall,[[-.021,.116,.054,.083,.012],[.037,.111,.054,.084,.012],
				[.043,.096,.054,.081,.012]],obsidian)
			C.line(wall,Vector3(-.094,.023,.082),Vector3(.094,.022,.082),.006,alloy,12)
			C.line(wall,Vector3(-.18,.086,.079),Vector3(.18,.086,.079),.002,glow)
		S.batch(wall)
	for j in 112:
		S.box(self,Vector3((j-56)*.018,-.46,-.79),Vector3(.01,.0016,.003),finish)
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
	C.line(wheel,Vector3(-.005,radius,0),Vector3(.005,radius,0),.0186,accent,24)
	for i in [-1,1]:
		S.box(wheel,Vector3(i*0.102,-0.004,0),Vector3(0.12,0.041,0.021),alloy,Vector3(0,0,0.12*i))
		S.box(wheel,Vector3(i*0.103,0,0.008),Vector3(0.098,0.03,0.019),obsidian)
		for j in 3:
			var button=Vector3(i*(.084+j*.018),0,.019)
			S.box(wheel,button,Vector3(.016,.023,.005),S.paint("#242830",.43))
			S.box(wheel,button+Vector3.BACK*.003,Vector3(.006,.0013,.001),glow)
			if j==1: S.box(wheel,button+Vector3.BACK*.003,Vector3(.0013,.006,.001),glow)
	S.box(wheel,Vector3(0,-0.102,0),Vector3(0.046,0.11,0.025),alloy)
	C.loft(wheel,[[-.068,.041,-.028,.019,.019],[-.055,.062,-.033,.033,.027],
		[.018,.087,-.029,.037,.028],[.049,.073,-.022,.034,.025],
		[.057,.056,-.018,.027,.019]],finish if open_cockpit else leather)
	C.ring(wheel,Vector3(0,0,0.036),0.024,0.026,alloy,Vector3(PI/2,0,0))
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
	var textile=leather.duplicate()
	textile.albedo_color=Color("#161b23")
	textile.uv1_scale=Vector3.ONE*10.
	var pad=S.paint("#313743",.65,0,.045)
	var ivory=S.paint("#e8e9de",.46,.04,.32)
	var red=S.paint("#b33118",.55,.06,.05)
	S.oval(hand,Vector3(.013*side,-.006,.011),Vector3(.036,.052,.031),textile)
	for i in 4:
		var y=.031-i*.019
		var tip=Vector3(side*(.004+i*.003),y,.012)
		var knuckle=tip+Vector3(side*.023,-.002,.011)
		var joint=tip+Vector3(-side*(.017-.002*i),.002,.006)
		C.line(hand,knuckle,joint,.0105,textile,12)
		C.line(hand,joint,joint+Vector3(-side*.004,0,-.025),.009,textile,12)
		S.oval(hand,knuckle,Vector3(.013,.011,.014),pad)
		S.oval(hand,joint,Vector3(.01,.01,.011),textile)
		C.line(hand,knuckle+Vector3.BACK*.012,tip+Vector3.BACK*.019,.0009,ivory)
	var thumb=S.oval(hand,Vector3(-side*.017,.001,.028),Vector3(.014,.031,.015),textile)
	thumb.rotation.z=-side*.56
	S.oval(hand,Vector3(-side*.028,.021,.028),Vector3(.012,.015,.012),pad)
	S.oval(hand,Vector3(.021*side,-.016,.034),Vector3(.026,.038,.012),textile)
	# Raised metacarpal guards, piped cuff and finger joint seams.
	for j in 4:
		var joint=Vector3(side*(.034-.001*j),.026-.014*j,.039)
		var guard=S.oval(hand,joint,Vector3(.013,.006,.006),pad)
		guard.rotation.z=-side*.28
		C.line(hand,joint+Vector3(-side*.009,0,.005),joint+Vector3(side*.009,-.005,.004),.0008,ivory)
	for i in 3:
		C.line(hand,Vector3(side*.004,-.012-i*.006,.046),Vector3(side*.032,-.002-i*.006,.046),.0014,red if i==2 else ivory)
	S.batch(hand)
	var sleeve=Node3D.new()
	add_child(sleeve)
	S.cyl(sleeve,Vector3(0,.5,0),.036,1,textile,.067,20)
	for j in 5:
		var crease=C.ring(sleeve,Vector3(0,.198+j*.052,0),.033+j*.0018,.045+j*.0018,textile)
		crease.rotation.z=side*(.14 if j%2 else -.09)
	for edge in [-1,1]:
		C.line(sleeve,Vector3(edge*.005,.164,.041),Vector3(edge*.005,.86,.065),.0014,ivory)
	for r in [[.056,.098,pad],[.105,.012,red],[.13,.026,textile],[.15,.005,ivory]]:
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
	mirror_mount.visible=r.opts.mirror and not open_cockpit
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
		var metal=S.paint(Color(color.x,color.y,color.z),0.23,0.42).duplicate()
		metal.emission_enabled=true
		metal.emission=Color("#ffac43")
		metal.emission_energy_multiplier=0.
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
	shell.material_override.next_pass=null
	shell.material_override.set_shader_parameter("glazed",false)
	shell.material_override.set_shader_parameter("artwork",car.lacquer.get_shader_parameter("artwork"))
	shell.material_override.set_shader_parameter("bonnet_view",true)
	var height=[0.328,0.382,0.48,0.321,0.339,.29,.26,.31,.34][car.model]
	hood.position=Vector3(0,-car.hood-height,car.length_z*0.435)
	isolate(hood)
	return hood
