extends SceneTree
const Run=preload("res://src/run.gd")
const World=preload("res://src/world.gd")
const Profile=preload("res://src/profile.gd")
var failures=0
var changes=0
var recycles=0

func check(ok,label):
	if ok: return
	if failures<12: printerr("FAIL ",label)
	failures+=1

func verify_road():
	for route in Run.COURSES:
		var active=[]
		for slot in range(-2800,2800):
			var id=World.section_id(slot,route)
			check(id>=0 and id<World.BLOCKS and id not in active,"premature section reuse")
			check(id%4==posmod(slot,4),"split landmark")
			active.append(id)
			if active.size()>World.BEHIND+World.AHEAD: active.pop_front()
		check(World.section_id(0,route)!=World.section_id(World.BLOCKS,route),"identical lap")

func verify_window():
	var w=World.new()
	# No rendering here. Parent the four nodes normally attached in _ready.
	for child in [w.cam,w.blur,w.sun,w.ads]: w.add_child(child)
	for i in World.BLOCKS:
		var piece=Node3D.new()
		piece.visible=false
		w.add_child(piece)
		w.track.append(piece)
	for index in [26,27,28,29,28,27,-2,-1,0,1,0,-1,-2,2500,2499]:
		w.load_sections(index)
		check(w.sections.size()==World.BEHIND+World.AHEAD+1,"full window")
		for j in w.sections.size():
			var slot=index+j-World.BEHIND
			var piece=w.sections[j]
			check(piece==w.track[World.section_id(slot,w.map)],"correct piece")
			var shape=w.section_shapes[j]
			check((shape*Vector3(0,0,10)).is_equal_approx(w.point(slot*20.-10.)),"road start")
			check((shape*Vector3(0,0,-10)).is_equal_approx(w.point(slot*20.+10.)),"road end")
			piece.visible=true
		for piece in w.track: check(piece.visible==(piece in w.sections),"retire stale scenery")
	w.free()

func verify_saves():
	var path="user://interrupt-"+str(Time.get_ticks_usec())+".json"
	var p=Profile.new(path)
	p.data.stamps=[1]
	check(p.save(),"first save")
	p.data.stamps.append(2)
	check(p.save(),"second save")
	DirAccess.rename_absolute(path,path+".tmp")
	p=Profile.new(path)
	check(p.data.stamps==[1,2] and not p.read_only and FileAccess.file_exists(path),"recover latest after rotation")
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	file.store_string("{")
	file.close()
	check(Profile.new(path).data.stamps==[1,2],"incomplete temporary write")
	DirAccess.remove_absolute(path)
	p=Profile.new(path)
	check(p.data.stamps==[1] and p.warning=="Restored backup","short write with no primary")
	check(p.save(),"can save following recovery")
	DirAccess.make_dir_absolute(path+".tmp")
	p.data.stamps.append(3)
	check(not p.save() and p.warning!="" and Profile.new(path).data.stamps==[1],"blocked temporary write preserves save")
	DirAccess.remove_absolute(path+".tmp")
	for suffix in ["",".bak",".tmp"]:
		file=FileAccess.open(path+suffix,FileAccess.WRITE)
		file.store_string("invalid")
		file.close()
	p=Profile.new(path)
	check(p.read_only and not p.save(),"protect damaged originals")
	for suffix in ["",".bak",".tmp"]:
		check(FileAccess.get_file_as_string(path+suffix)=="invalid","preserve damaged bytes")
		DirAccess.remove_absolute(path+suffix)

func verify_traffic(tier,route,seed_id):
	var opts=Profile.DEFAULTS.duplicate()
	opts.weave=seed_id!=0
	opts.slow=true
	var r=Run.new(opts,tier,route,true,0,seed_id,(seed_id+route)%Run.Spec.FILES.size())
	r.start=0
	var last_change=-10000
	for frame in 3600:
		r.step(true,false,0.0,false,frame%900<300)
		r.events.clear()
		var weaving=0
		for t in r.traffic:
			if absf(t.d-t.old_d)<0.00001 and absf(t.d)>160: recycles+=1
			if t.turn:
				weaving+=1
				check(tier>0 and opts.weave and int(t.to/2)==int(t.lane/2),"illegal turn")
				if t.turn==299:
					check(frame-last_change>=[0,24,45,30,20][tier]*60,"turn frequency")
					last_change=frame
					changes+=1
			if frame%10==0:
				for other in r.traffic:
					if is_same(other,t) or signf(other.v)!=signf(t.v): continue
					check(absf(t.d-other.d)>20.0,"spacing tier %d route %d seed %d frame %d"%[tier,route,seed_id,frame])
		check(weaving<=1,"multiple lane changes")
	check(r.stats.hits==0,"assisted impact %d/%d/%d"%[tier,route,seed_id])

func _initialize():
	verify_road()
	verify_window()
	verify_saves()
	for tier in 5:
		for route in Run.COURSES:
			for seed_id in [0,1,43,5729]: verify_traffic(tier,route,seed_id)
	check(changes>0 and recycles>0,"traffic exercised")
	print(Run.LEVELS.size()*Run.COURSES.size()*4," seeded drives, ",changes," indicators, ",recycles," distant resets, ",failures," failures")
	quit(int(failures>0))
