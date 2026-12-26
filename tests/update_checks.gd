extends SceneTree
const Updater=preload("res://src/updater.gd")
const Profile=preload("res://src/profile.gd")
var failures=0
var checks=0
func verify(result,label):
	checks+=1
	if not result:
		printerr("FAIL ",label)
		failures+=1

func _initialize():
	var updater=Updater.new()
	updater.transition("checking")
	updater.received(HTTPRequest.RESULT_CANT_CONNECT,0,[],PackedByteArray())
	verify(updater.state=="error" and updater.failures==1 and updater.retry_after-Time.get_ticks_msec()<=20000,"retry first offline startup")
	updater.transition("checking")
	updater.transition("current")
	verify(updater.failures==0 and updater.retry_after>Time.get_ticks_msec()+290000,"resume ordinary checks after recovery")
	updater.http.free()
	updater.free()
	for a in ["0.4.0","0.9.9","1.0.0","1.25.46"]:
		verify(not Updater.newer(a,a),"no reinstall")
	verify(Updater.newer("0.10.0","0.9.99"),"numeric comparison")
	verify(not Updater.newer("0.3.1","0.4.0"),"no downgrade")
	for bad in ["01.0.2","2.0","0.4.0-beta","latest","../../2","-1.1.1","1.1.13\n",null]:
		verify(not Updater.newer(bad,"0.0.1"),"reject malformed version")
	var test_dir=ProjectSettings.globalize_path("user://qa-"+str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(test_dir)
	var old=test_dir+"/old"
	var new_path=test_dir+"/new"
	var legacy=Profile.new(old)
	legacy.data.slot=3
	legacy.data.options.music=17
	legacy.data.stamps=[0,1]
	legacy.data.cars[3].name="TEST"
	legacy.data.records={"test":{"time":{"value":192,"car":"SUV","metres":32,"hits":0,"date":"test"}}}
	verify(legacy.save(),"seed profile")
	verify(legacy.save(),"backup")
	var output=Profile.new(new_path)
	output.migrate(old)
	verify(FileAccess.get_sha256(old)==FileAccess.get_sha256(new_path),"migration")
	output=Profile.new(new_path)
	verify(output.data.records.test.time.value==192 and output.data.cars[3].name=="TEST" and output.data.options.music==17,"reload")
	var f=FileAccess.open(old,FileAccess.WRITE)
	f.store_string("{")
	f.close()
	DirAccess.remove_absolute(new_path)
	output.migrate(old)
	verify(FileAccess.get_sha256(old+".bak")==FileAccess.get_sha256(new_path),"recover legacy backup")
	var info={"bytes":1,"hash":FileAccess.get_sha256(old)}
	verify(Updater.matches(old,info),"matching file")
	info.hash="0".repeat(64)
	verify(not Updater.matches(old,info),"reject tampered download")
	info.bytes=99
	verify(not Updater.matches(old,info),"reject truncation")
	for file in [old,old+".bak",new_path]: DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(test_dir)
	for path in OS.get_cmdline_user_args():
		var bytes=FileAccess.get_file_as_bytes(path)
		for os in ["macOS","Windows","Linux"]:
			var signed_asset=Updater.verified(bytes,os)
			verify(signed_asset.get("name")==Updater.PACKAGES[os],"signed "+os)
		var env=JSON.parse_string(bytes.get_string_from_utf8())
		env.body+=" "
		verify(Updater.verified(JSON.stringify(env).to_utf8_buffer(),"macOS").is_empty(),"tampered feed")
	print("UPDATES ",checks," checks, ",failures," failures")
	quit(int(failures>0))
