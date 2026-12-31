extends SceneTree
const Profile=preload("res://src/profile.gd")
const Field=preload("res://src/competition.gd")
const Run=Field.Run
const Album=preload("res://src/collection.gd")
var file="user://review-records-%d.json"%Time.get_ticks_usec()
var tests=0
var failures=0

func check(ok,message):
	tests+=1
	if not ok:
		failures+=1
		printerr("FAIL ",message)

func candy(profile):
	var f=Field.new(profile.data.options,4,6,9000,311830,0,2,1,false)
	var r=f.cars[0]
	var goal=r.x
	profile.begin_competition(r)
	for tick in 6000:
		if tick%9==0 and r.nose()>130.:
			var best=INF
			for p in r.pickups.nearby:
				if p.at.y>r.distance+1. and p.at.y<best:
					best=p.at.y
					goal=p.at.x
			for q in f.cars.slice(1):
				if q.finished or q.recovery: continue
				if absf(f.delta(r,q))<15. and q.x>=minf(goal,r.x)-1.95 and q.x<=maxf(goal,r.x)+1.95:
					goal=r.x
		var t=tick-180
		f.step(t>=12,false,signf(goal-r.x) if absf(goal-r.x)>.18 else 0.,false,t>=240 and (t-240)%1500<300)
		if f.closed: break
	check(f.closed and f.rank==1 and r.pickups.count>=Run.item_target(r.finish_m),"collector win")
	check(profile.record(r).saved and profile.record(r).saved,"idempotent save")
	print("Collector ",r.race_result.place," items ",r.pickups.count," time ",r.finish_us)
	return r.pickups.count

func _initialize():
	var profile=Profile.new(file)
	profile.data.player="A"
	var count=candy(profile)
	check(candy(profile)==count,"repeat")
	var p=Profile.new(file)
	var book=p.data.competition
	var cards=Album.bests(p.data.records,book)
	check(book.wins==2 and book.finishes==2 and cards[6]==count and cards[Album.Art.CUP]==1,"two wins reload")
	check(not p.data.stamps and not p.data.records,"no Solo progress")
	# Feed two known finishes to the record writer without changing the race physics.
	var key=""
	for pair in [[3,46900128],[1,47075822]]:
		var r=Field.new(p.data.options,2,0,9000,311228,0,2,1,false).cars[0]
		p.begin_competition(r)
		r.finished=true
		r.race_result.merge({"time":pair[1],"place":pair[0],"tie":1,"items":2})
		key=r.race_result.key
		check(p.record(r).saved,"save distinct result")
	var best=Profile.new(file).data.competition.bests[key]
	check(best.time==46900128 and best.fastest_place==3 and best.place==1 and best.place_time==47075822,"associated bests")
	for level in 5:
		var cfg=Profile.DEFAULTS.duplicate()
		cfg.cruise=true
		var r=Run.new(cfg,level,0,false,9000,311226+level)
		for tick in 18000:
			r.step(false,false,0.,false,false)
			if r.finished: break
		check(r.finished and r.medals()==0,"cruise keeps stamp separate from medals")
	var solo=Run.new(Profile.DEFAULTS,0,0,false,9000,311226)
	var goal=solo.x
	for tick in 10000:
		if tick%9==0:
			var best_distance=INF
			for item in solo.pickups.nearby:
				if item.at.y>solo.distance+1. and item.at.y<best_distance:
					best_distance=item.at.y
					goal=item.at.x
			for other in solo.traffic:
				if other.d>0 and other.d<maxf(25.,solo.speed*.38) and absf(goal-other.x)<2.25:
					goal=-1.75 if other.x< -3.5 else -5.25
		solo.step(true,false,signf(goal-solo.x) if absf(goal-solo.x)>.18 else 0.,false,solo.elapsed>=240 and (solo.elapsed-240)%1500<300)
		if solo.finished: break
	print("Solo medals ",solo.medals()," items ",solo.pickups.count," pass ",solo.clean_pass)
	check(solo.finished and solo.medals()&2 and solo.medals()&4,"active medals")
	check(p.record(solo).saved and Profile.new(file).medal_bits(0,0)==solo.medals(),"persist medals")
	check(p.switch_player("B") and p.medal_total()==0 and not p.data.competition,"isolation")
	check(p.switch_player("A") and p.medal_bits(0,0)==solo.medals(),"restore medals")
	print("Record review ",tests," checks, ",failures," failures")
	quit(int(failures>0))
