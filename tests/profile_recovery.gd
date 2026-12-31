extends SceneTree
const Profile=preload("res://src/profile.gd")
var failures=0
var checks=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func write(path,text):
	var out=FileAccess.open(path,FileAccess.WRITE)
	out.store_string(text)
	out.close()

func _initialize():
	var dir="user://restore-%d"%Time.get_ticks_usec()
	DirAccess.make_dir_absolute(dir)
	var path=dir.path_join("profile.json")
	var p=Profile.new(path)
	check(p.switch_player("Ari"),"initial save")
	var old=Profile.new(path)
	p.data.stamps=[1,2]
	check(p.save(),"record progress")
	check(not old.switch_player("Stale") and old.data.player=="Ari","rollback stale instance")
	check(Profile.new(path).data.stamps==[1,2],"keep newer primary")
	var backup=FileAccess.get_sha256(path+".bak")
	check(p.save(true) and FileAccess.get_sha256(path+".bak")==backup,"background save preserves backup")
	write(path+".damaged","previous evidence")
	write(path,"invalid")
	p=Profile.new(path)
	check(p.warning=="Restored backup" and not p.read_only,"recover from backup")
	check(FileAccess.get_sha256(path)==backup and FileAccess.get_sha256(path+".bak")==backup,"two valid copies after repair")
	check(FileAccess.get_file_as_string(path+".damaged")=="previous evidence" and FileAccess.get_file_as_string(path+".damaged.1")=="invalid","keep both damaged copies")
	check(Profile.new(path).warning=="","restart without repeated repair")
	DirAccess.remove_absolute(path)
	DirAccess.make_dir_absolute(path+".recovering")
	p=Profile.new(path)
	check(p.read_only and p.data.player=="Ari" and not p.save(),"blocked repair opens read only")
	check(FileAccess.get_sha256(path+".bak")==backup,"blocked repair preserves backup")
	DirAccess.remove_absolute(path+".recovering")
	var pending=p.data.duplicate(true)
	pending.stamps=[3]
	pending.erase("unlocked")
	write(path+".tmp",JSON.stringify(pending))
	p=Profile.new(path)
	check(p.data.stamps==[3] and p.open_level()==0 and not p.read_only,"interrupted save with legacy unlocks")
	check(FileAccess.get_sha256(path+".bak")==backup,"pending save wins before older backup")
	for i in 100:
		p.data.clock=i
		check(p.save() and Profile.new(path).data.clock==i,"rotation %d"%i)
	write(path+".tmp",JSON.stringify(pending))
	check(Profile.new(path).data.clock==99,"primary wins before rotation")
	for suffix in ["",".bak",".tmp",".damaged",".damaged.1"]:
		DirAccess.remove_absolute(path+suffix)
	DirAccess.remove_absolute(dir)
	print("Profile recovery ",checks," checks, ",failures," failures")
	quit(int(failures>0))
