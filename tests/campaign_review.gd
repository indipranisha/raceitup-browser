extends SceneTree
# Drive every event and reopen its save before starting the next one.
const Profile=preload("res://src/profile.gd")
const Run=Profile.Run

func _initialize():
	var failures=0
	for cruise in [true,false]:
		var path="user://campaign-review-%d.json"%Time.get_ticks_usec()
		var p=Profile.new(path)
		p.data.options.cruise=cruise
		p.data.player="Campaign"
		var completed=0
		for level in 5:
			for route in Run.COURSES:
				if level!=p.open_level(): failures+=1
				var r=Run.new(p.data.options,level,route,false,p.data.clock,311226+route*100+level)
				for tick in 20000:
					r.step(not cruise,false,0.,false,false)
					r.events.clear()
					if r.finished: break
				if not r.finished or not p.record(r).saved: failures+=1
				p=Profile.new(path)
				completed+=1
				if p.data.stamps.size()!=completed or not p.data.stamps.has(Run.stamp(level,route)): failures+=1
		if p.medal_total()!=0: failures+=1
		print("Campaign cruise=",cruise," stamps=",p.data.stamps.size()," medals=",p.medal_total()," failures=",failures)
	quit(int(failures>0))
