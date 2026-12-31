extends RefCounted
const Car = preload("car.gd")
const Run = preload("run.gd")
const DEFAULTS = {"junctions":true,"goals":true,"compact":false,"cruise":false,"length_m":Run.DEFAULT_LENGTH,"auto_lights":true,"assist":false,"weave":true,"slow":false,"limit":Run.FULL_SPEED,"random_speed":Run.RANDOM_SPEEDS[0],"reduced":false,"hints":true,"voice":false,"sound":65,"music":30,"mute":false,"graphics":0,"blur":true,"mirror":true,"speech":65,"view":0}
var data = {"course_count":Run.COURSES.size(),"speed_revision":4,"version":1,"options":DEFAULTS.duplicate(),"cars":[],"slot":0,"clock":0,"stamps":[],"records":{},"queue":[]}
const Paths=preload("install_paths.gd")
var file:String
var read_only=false
var warning = ""
var recent_key=""
var improvements=[]

func medal_bits(tier,route):
	return int(data.get("medals",{}).get(str(Run.stamp(tier,route)),0))

func medal_total():
	var total=0
	for bits in data.get("medals",{}).values():
		for flag in [1,2,4]:
			if int(bits)&flag: total+=1
	return total

# A second running copy must not rotate stale data over a newer profile.
var primary_hash=""
func _init(location="",legacy="user://profile.json"):
	file = location if location else Paths.data_dir().path_join("profile.json")
	if OS.has_feature("web"):
		if not location and not OS.is_userfs_persistent():
			read_only=true
			warning="Browser storage is unavailable"
		data.options.graphics=1
		data.options.blur=false
		data.options.mirror=false
	data.player=""
	data.others={}
	data.unlocked=0
	for i in Car.TYPES.size(): data.cars.append(Car.design(i))
	if not location:
		if DirAccess.make_dir_recursive_absolute(file.get_base_dir())!=OK:
			warning="Move RaceItUp to a writable folder to save"
			read_only=true
		elif not read_only and not FileAccess.file_exists(file) and not FileAccess.file_exists(file+".bak") and not FileAccess.file_exists(file+".tmp"):
			migrate(legacy)
	# A completed primary wins until it has been rotated. If the app closed
	# between renames, recover the verified pending write before the older backup.
	for suffix in ["",".tmp",".bak"]:
		if not FileAccess.file_exists(file+suffix): continue
		var parsed = JSON.new()
		var original=FileAccess.get_file_as_string(file+suffix)
		if parsed.parse(original)==OK and valid(parsed.data):
			data = parsed.data
			# Unrestricted was stored as 90 in the earliest profiles, then 158 and 200.
			var limit=data.options.get("limit")
			if limit==158 or limit==200 or (not data.has("speed_revision") and limit==90):
				data.options.limit=Run.FULL_SPEED
			data.speed_revision=4
			data.options.erase("duration") # Legacy timed records retain their own keys.
			data.options.merge(DEFAULTS)
			if data.has("posters"): data.posters=data.posters.map(func(id): return int(id))
			data.slot = int(data.slot)
			data.stamps = data.stamps.map(func(value): return int(value))
			data.queue = data.queue.map(func(value): return int(value))
			data.options.view = int(data.options.view)
			data.clock = int(data.clock)
			if not data.has("player"):
				# Single-driver saves predate Candy Circuit.
				data.player=""
				data.others={}
				data.unlocked=0
				preserve_unlocks(data,5)
			else:
				for other in data.others.values():
					other.stamps=other.stamps.map(func(value): return int(value))
				if not data.has("course_count"):
					preserve_unlocks(data,6)
					for other in data.others.values(): preserve_unlocks(other,6)
			data.unlocked=int(data.get("unlocked",0))
			data.course_count=Run.COURSES.size()
			for i in range(data.cars.size(),Car.TYPES.size()): data.cars.append(Car.design(i))
			if suffix:
				warning = "Restored backup" if suffix==".bak" else "Recovered interrupted save"
				if not read_only and FileAccess.file_exists(file):
					var damaged=file+".damaged"
					var n=0
					while FileAccess.file_exists(damaged):
						n+=1
						damaged=file+".damaged."+str(n)
					if DirAccess.rename_absolute(file,damaged)!=OK:
						read_only=true
				if not read_only and suffix==".tmp":
					# Never reopen our only valid copy for WRITE.
					read_only=DirAccess.rename_absolute(file+suffix,file)!=OK
				if not read_only and suffix==".bak":
					# Make the primary usable immediately. Keep the backup intact
					# even if the disk fills or the game closes during repair.
					read_only=not restore_backup(original)
				if read_only: warning="Recovered save is read-only"
			if not read_only: primary_hash=original.sha256_text()
			return
		warning = "Save could not be opened"

	# Never overwrite damaged saves with a new empty profile.
	if warning=="Save could not be opened": read_only=true

func restore_backup(original):
	var staging=file+".recovering"
	var out=FileAccess.open(staging,FileAccess.WRITE)
	if not out: return false
	out.store_string(original)
	out.flush()
	var ok=out.get_error()==OK
	out.close()
	if ok and FileAccess.get_file_as_bytes(staging)==original.to_utf8_buffer() and DirAccess.rename_absolute(staging,file)==OK:
		return true
	DirAccess.remove_absolute(staging)
	return false

func migrate(legacy):
	for suffix in ["",".tmp",".bak"]:
		var source=legacy+suffix
		if not FileAccess.file_exists(source): continue
		var original=FileAccess.get_file_as_string(source)
		var parsed=JSON.new()
		if parsed.parse(original)!=OK or not valid(parsed.data):
			warning="Old save could not be opened"
			read_only=true
			continue
		var tmp=file+".migrating"
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(source),tmp)==OK and FileAccess.get_file_as_string(tmp)==original and DirAccess.rename_absolute(tmp,file)==OK:
			warning=""
			primary_hash=original.sha256_text()
			read_only=false
			return
		warning="Cannot copy old save"
		read_only=true
		return

func number(n):
	return (n is float or n is int) and is_finite(n)

func index_ok(n,last):
	return number(n) and n==floor(n) and n>=0 and n<=last

func png_ok(text):
	if not text is String or text.length()>1100000: return false
	var bytes=Marshalls.base64_to_raw(text)
	if bytes.size()<24 or bytes.slice(0,8).hex_encode()!="89504e470d0a1a0a": return false
	for k in [16,20]:
		var span=bytes.slice(k,k+4).hex_encode().hex_to_int()
		if span<1 or span>384: return false
	return Image.new().load_png_from_buffer(bytes)==OK

func valid_car(d):
	if not d is Dictionary: return false
	if not d.has("stripes"): d.stripes=false
	if not d.has_all(Car.design().keys()) or not d.parts is Dictionary or not d.vinyl is Dictionary: return false
	var bounds={"model":Car.TYPES.size()-1,"tyre":2,"tint":3,"horn":Car.HORNS.size()-1,"finish":2}
	for k in bounds:
		if not index_ok(d[k],bounds[k]): return false
	for k in ["brand","name","body","glass","logo"]:
		if not d[k] is String: return false
	if not d.stripes is bool or d.brand.length()>20 or d.name.length()>12: return false
	if d.logo not in ["","initials"] and not png_ok(d.logo): return false
	for c in d.parts.values()+[d.body,d.glass]:
		if not c is String or not Color.html_is_valid(c): return false
	for panel in d.vinyl:
		var marks=d.vinyl[panel]
		if not panel in Car.PARTS or not marks is Array or marks.size()>2: return false
		for mark in marks:
			if not mark is Dictionary or not mark.has_all(["x","y","angle","scale","flip","symbol","color"]): return false
			if not mark.flip is bool or not mark.symbol is String or not mark.color is String or not Color.html_is_valid(mark.color): return false
			for k in ["x","y","scale","angle"]:
				if not number(mark[k]): return false
			if mark.scale<=0 or mark.scale>1 or absf(mark.x)>1 or absf(mark.y)>1 or absf(mark.angle)>360: return false
			if mark.has("image") and not png_ok(mark.image): return false
	return true

func valid(v):
	if not (v is Dictionary and v.get("version")==1 and v.get("options") is Dictionary and v.get("cars") is Array and v.cars.size() in [5,Car.TYPES.size()] and v.get("records") is Dictionary and v.get("stamps") is Array and v.get("queue") is Array): return false
	if not index_ok(v.get("slot"),v.cars.size()-1) or not index_ok(v.get("clock"),35999): return false
	if v.has("posters"):
		if not v.posters is Array or v.posters.size()>6: return false
		for id in v.posters:
			if not index_ok(id,5) or v.posters.count(id)!=1: return false
	for d in v.cars:
		if not valid_car(d): return false
	var allowed={"length_m":Run.LENGTHS,"limit":Run.LIMITS+[158,200],"random_speed":Run.RANDOM_SPEEDS}
	for key in DEFAULTS:
		var val=v.options.get(key,DEFAULTS[key])
		if DEFAULTS[key] is bool:
			if not val is bool: return false
		elif allowed.has(key):
			if not number(val) or not int(val) in allowed[key] or int(val)!=val: return false
		elif not index_ok(val,Run.VIEWS.size()-1 if key=="view" else (3 if key=="graphics" else 100)): return false
	if v.has("player"):
		if not v.player is String or v.player.length()>18 or not v.get("others") is Dictionary: return false
		if not valid_scores(v): return false
		var names=[v.player.to_lower()]
		for name in v.others:
			if not name is String or name.is_empty() or name.length()>18 or name.to_lower() in names: return false
			names.append(name.to_lower())
			if not valid_scores(v.others[name]): return false
	else:
		if not valid_scores(v): return false
	for song in v.queue:
		if not index_ok(song,19) or v.queue.count(song)!=1: return false
	return true

func valid_scores(v):
	if not v is Dictionary or not v.get("records") is Dictionary or not v.get("stamps") is Array or not index_ok(v.get("unlocked",0),4): return false
	if not valid_competition(v.get("competition",{})): return false
	var medals=v.get("medals",{})
	if not medals is Dictionary: return false
	for key in medals:
		if not key is String or not key.is_valid_int() or str(int(key))!=key or not index_ok(int(key),34) or not index_ok(medals[key],7): return false
	for stamp in v.stamps:
		if not index_ok(stamp,Run.COURSES.size()*Run.LEVELS.size()-1) or v.stamps.count(stamp)!=1: return false
	for record_set in v.records.values():
		if not record_set is Dictionary: return false
		for k in record_set:
			if k=="last":
				if not record_set[k] is Dictionary: return false
				for total in record_set[k].values():
					if not number(total) or total<0: return false
				continue
			var metric=record_set[k]
			if not metric is Dictionary or not metric.get("car") is String or not metric.get("date") is String: return false
			for value in ["value","hits","metres"]:
				if not number(metric.get(value)): return false
	return true

func save(skip_unchanged=false):
	if read_only: return false
	warning=""
	var present=FileAccess.file_exists(file)
	if (present and FileAccess.get_sha256(file)!=primary_hash) or (not present and primary_hash!="" and FileAccess.get_sha256(file+".bak")!=primary_hash):
		warning="Save changed elsewhere. Reopen the game."
		return false
	var payload=JSON.stringify(data)
	var digest=payload.sha256_text()
	# Repeated focus changes must not replace a distinct backup with a duplicate.
	if skip_unchanged and present and digest==primary_hash: return true
	var tmp = FileAccess.open(file+".tmp",FileAccess.WRITE)
	if not tmp:
		warning = "Cannot save"
		return false
	tmp.store_string(payload)
	tmp.flush()
	var ok = tmp.get_error()==OK
	tmp.close()
	# A short write may surface only when the file is flushed or closed.
	# Verify bytes before rotating either generation.
	if ok and FileAccess.get_file_as_bytes(file+".tmp")==payload.to_utf8_buffer():
		if FileAccess.file_exists(file) and DirAccess.rename_absolute(file,file+".bak")!=OK:
			warning = "Backup failed"
			return false
		if DirAccess.rename_absolute(file+".tmp",file)==OK:
			primary_hash=digest
			return true
		# Leave the backup intact. A partial copy could replace it on retry.
	warning = "Cannot save"
	return false

func players():
	var names=data.others.keys()
	if data.player: names.append(data.player)
	names.sort_custom(func(a,b): return a.naturalnocasecmp_to(b)<0)
	return names

func scores(name):
	return data.records if name==data.player else data.others[name].records

func switch_player(raw):
	var name=raw.strip_edges()
	if name.is_empty() or name.length()>18 or "\n" in name or "\t" in name or "\r" in name: return false
	for existing in players():
		if name.nocasecmp_to(existing)==0: name=existing
	if data.player==name: return save()
	var old=data.player
	var prior={"medals":data.get("medals",{}),"competition":data.get("competition",{}),"records":data.records,"stamps":data.stamps,"unlocked":data.unlocked}
	var next=data.others.get(name)
	# The first named player inherits the old single-driver save.
	if old:
		data.others[old]=prior
		data.others.erase(name)
		data.competition=next.get("competition",{}) if next else {}
		data.medals=next.get("medals",{}) if next else {}
		data.records=next.records if next else {}
		data.stamps=next.stamps if next else []
		data.unlocked=int(next.unlocked) if next else 0
	data.player=name
	if save():
		recent_key=""
		return true
	data.player=old
	data.others.erase(old)
	if next: data.others[name]=next
	data.competition=prior.competition
	data.medals=prior.medals
	data.records=prior.records
	data.stamps=prior.stamps
	data.unlocked=prior.unlocked
	return false

# Grandfather progress without granting a stamp for a route never driven.
func preserve_unlocks(driver,previous_count):
	var previous=Run.COURSES.slice(0,previous_count)
	driver.unlocked=int(driver.get("unlocked",0))
	for level in range(driver.unlocked,4):
		for course in previous:
			if not driver.stamps.has(Run.stamp(level,course)): return
		driver.unlocked=level+1

func open_level():
	for tier in range(int(data.unlocked),5):
		if count(tier)<Run.COURSES.size(): return tier
	return 4

func count(level):
	var n = 0
	for j in Run.COURSES:
		if data.stamps.has(Run.stamp(level,j)): n += 1
	return n

func valid_competition(book):
	if not book is Dictionary: return false
	if book.is_empty(): return true
	if not book.get("bests") is Dictionary: return false
	for field in ["starts","wins","shared","podiums","finishes","withdrawals"]:
		if not index_ok(book.get(field),2147483647): return false
	for key in book.get("bests",{}):
		var entry=book.bests[key]
		if not entry is Dictionary or not index_ok(entry.get("place"),5) or entry.place<1: return false
		if not number(entry.get("time")) or entry.time<=0: return false
		for metric in ["fastest_place","place_time"]:
			if entry.has(metric) and (not number(entry[metric]) or entry[metric]<=0): return false
	var cards=book.get("cards",{})
	if not cards is Dictionary: return false
	for key in cards:
		if key not in Run.MAPS or not index_ok(cards[key],50): return false
	if not book.has("last"): return true
	var result=book.last
	if not result is Dictionary or not result.get("key") is String: return false
	var bounds={"car":8,"route":7,"tier":4,"difficulty":2,"day":2}
	for field in bounds:
		if not index_ok(result.get(field),bounds[field]): return false
	return number(result.get("length")) and int(result.length) in Run.LENGTHS

func begin_competition(r):
	var info=r.race_result
	if info.has("id"): return
	if not data.has("competition") or not data.competition:
		data.competition={"starts":0,"finishes":0,"wins":0,"shared":0,"podiums":0,"withdrawals":0,"bests":{}}
	var book=data.competition
	# A pre-upgrade save retained one result. Preserve those items before
	# replacing the last race with an in-progress entry.
	if not book.has("cards"):
		book.cards={}
		var last=book.get("last",{})
		if last.get("place",0) and number(last.get("items")):
			book.cards[Run.MAPS[int(last.route)]]=clampi(int(last.items),0,50)
	book.starts=int(book.get("starts",0))+1
	info.id=book.starts
	book.last=info.duplicate()

func record_competition(r):
	var info=r.race_result
	if info.has("id") and not info.has("recorded"):
		var book=data.competition
		info.recorded=true
		if r.finished:
			book.finishes+=1
			if info.place==1:
				if info.tie==1: book.wins+=1
				else: book.shared+=1
			if info.place<=3: book.podiums+=1
			var best=book.bests.get(info.key,info)
			info.best=not book.bests.has(info.key) or info.time<best.time
			# Store both associations. Never infer a pairing for a legacy best.
			var entry=best.duplicate() if book.bests.has(info.key) else {}
			if info.best or info.time==best.time and info.place<entry.get("fastest_place",5):
				entry.fastest_place=info.place
			if info.place<best.place or (info.place==best.place and info.time<=entry.get("place_time",INF)):
				entry.place_time=info.time
			entry.place=mini(best.place,info.place)
			entry.time=mini(best.time,info.time)
			book.bests[info.key]=entry
			if not book.has("cards"): book.cards={}
			var map=Run.MAPS[info.route]
			book.cards[map]=maxi(book.cards.get(map,0),info.items)
		else: book.withdrawals+=1
		book.last=info.duplicate()
	return {"saved":save(),"wins":[]}

func record(r):
	if r.entrant>=0: return record_competition(r)
	if not r.random_drive: data.clock = r.world
	var improved = []
	improvements.clear()
	if r.active>0 and (r.roam or r.finished):
		var id = Run.stamp(r.level,r.route)
		if not r.roam:
			if not data.stamps.has(id): data.stamps.append(id)
			if not data.has("medals"): data.medals={}
			data.medals[str(id)]=medal_bits(r.level,r.route)|r.medals()
		var key = "%s · L%d · %s · %s%s%s%s"%[Run.MAPS[r.route],r.level+1,"Free" if r.roam else "%.2f km"%(r.finish_m/1000.0),"Cruise" if r.opts.cruise else "Manual",(" + assist" if r.opts.assist else "")+(" + slow" if r.level>=2 and r.opts.slow else ""),"" if r.opts.weave else " steady","" if r.opts.limit==Run.FULL_SPEED else " %d"%r.opts.limit]
		recent_key=key
		var record_set = data.records.get(key,{})
		var result = r.result()
		for metric in result:
			var value = result[metric]
			if metric in ["split","time"] and not value: continue
			var prev = record_set.get(metric)
			var win = not prev
			if prev:
				win = value<prev.value if metric in ["time","split","hits"] else value>prev.value
				if metric=="time" and value==prev.value:
					win = r.stats.hits<prev.hits
			if win:
				improved.append(metric)
				improvements.append({"metric":metric,"change":value-prev.value if prev else null})
				record_set[metric] = {"value":value,"metres":result.metres,"hits":r.stats.hits,"date":Time.get_date_string_from_system(),"car":Car.TYPES[r.model]}
		record_set.last = result
		data.records[key] = record_set
	# Keep the new record in memory even if storage is temporarily unavailable.
	# Retrying saves the same state without evaluating personal bests twice.
	return {"saved":save(),"wins":improved}
