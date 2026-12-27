extends SceneTree
const Run=preload("res://src/run.gd")
const Tour=preload("res://src/tour.gd")
const Profile=preload("res://src/profile.gd")
const Ads=preload("res://src/roadside_ads.gd")
var failed=0
func expect(ok,desc):
	if ok: return
	failed+=1
	printerr("FAIL: ",desc)
func _initialize():
	for level in 5:
		var r=Run.new(Profile.DEFAULTS,level,5,true,0,41)
		r.start=0
		r.tour.vehicles.clear()
		for j in 420: r.step(true,false,0,false,false)
		expect(r.speed==[90,120,150,180,210][level],"tier "+str(level))
		r.step(true,false,0,false,true)
		expect(r.speed<Run.CAPS[level]+.1,"tour gradual boost")
		for j in 89: r.step(true,false,0,false,true)
		expect(is_equal_approx(r.speed,[150,180,210,240,270][level]),"tour boosted speed")
		for j in 14300:
			r.step(true,false,0,false,false)
			r.events.clear()
		expect(r.tour.seen.size()==10 and r.tour.gates>=1,"ten landmarks, gates "+str(level))
		expect(r.tour.found.size()>=10 and not r.stats.hits,"star circuit")
		expect(not r.finished,"roam remains open")
		r.crash()
		var saved=r.path
		for j in 240:r.step(true,false,0,false,true)
		expect(r.shield==300 and r.path==saved and not r.boost,"tour recovery")
	var tunnel=Run.new(Profile.DEFAULTS,0,5,true,0,42).tour
	tunnel.region=6
	tunnel.pos=Tour.radial(6*Tour.STEP)*Tour.INNER
	expect(tunnel.enclosure()==1.,"covered pass")
	tunnel.pos=Tour.radial(6*Tour.STEP)*Tour.R
	expect(tunnel.enclosure()==0.,"open road")
	var links=[.5]
	for id in Tour.PASSES: links.append(id+Tour.PASS_OFFSET)
	for sector in links:
		for origin in [Tour.R,Tour.INNER]:
			var ride=Run.new(Profile.DEFAULTS,0,5,true,0,42)
			ride.start=0
			ride.tour.vehicles.clear()
			ride.tour.yaw=Tour.STEP*sector-11/origin
			ride.tour.pos=Tour.radial(ride.tour.yaw)*(origin-3.5)
			ride.base=49
			ride.step(true,false,-1 if origin==Tour.R else 1,false,false)
			for j in 762: ride.step(true,false,0,false,false)
			expect(ride.stats.hits==0 and Tour.lane(ride.tour.pos)!=origin and not ride.tour.crossing,"assisted connector "+str(origin))
			if sector==.5:
				expect(ride.tour.found.size()>0,"shortcut star")
			else:
				expect(ride.tour.passes.has(roundi(sector)),"scenic pass "+str(sector))
	var path=ProjectSettings.globalize_path("user://qa-world-"+str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(path)
	var profile=Profile.new(path+"/profile.json")
	var ads=Ads.new()
	ads.refresh(profile)
	expect(ads.selected.is_empty(),"no automatic advertising")
	var img=Image.create(48,80,false,Image.FORMAT_RGB8)
	img.fill(Color.CORAL)
	img.save_png(path+"/test.png")
	for j in 10:
		expect(ads.import_picture(path+"/test.png")=="","upload local image")
	expect(ads.import_picture(path+"/test.png")!="","eleventh image blocked")
	profile.data.posters=[0,1,2,3,4,5]
	profile.save()
	ads.refresh(Profile.new(profile.file))
	expect(ads.selected.size()==16,"10 pictures and 6 optional posters survive restart")
	# Walk more than one 28-section cycle, including travelling backwards.
	for count in range(16,0,-1):
		ads.selected.resize(count)
		for start in [-64,0,28]:
			for offset in [1,3]:
				var seen={}
				for i in count:
					var slot=ads.road_slot(start+i*4+offset)
					seen[posmod(slot,count)]=true
				expect(seen.size()==count,"all %d designs on sign type %d"%[count,offset])
	for key in ads.gallery:DirAccess.remove_absolute(ads.directory.path_join(key))
	DirAccess.remove_absolute(ads.directory)
	ads.free()
	var old=profile.data.duplicate(true)
	# Each entry is [stored revision, old setting, expected setting].
	for entry in [[0,35,35],[0,90,Run.FULL_SPEED],[2,158,Run.FULL_SPEED],[2,90,90],[2,120,120],[3,200,Run.FULL_SPEED],[3,90,90],[4,300,Run.FULL_SPEED]]:
		if entry[0]: old.speed_revision=entry[0]
		else: old.erase("speed_revision")
		old.options.limit=entry[1]
		var file=FileAccess.open(profile.file,FileAccess.WRITE)
		file.store_string(JSON.stringify(old))
		file.close()
		expect(Profile.new(profile.file).data.options.limit==entry[2],"speed migration "+str(entry))
	DirAccess.remove_absolute(profile.file)
	DirAccess.remove_absolute(path+"/test.png")
	DirAccess.remove_absolute(path)
	print("World Tour, speed, migration and 10 posters: ",failed," failures")
	quit(int(failed>0))
