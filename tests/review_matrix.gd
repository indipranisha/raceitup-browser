extends SceneTree
# Standalone deterministic review. Use -- <batch> [metres] [model] for a subset.
# Print CSV-compatible rows for external comparison; never opens a profile.
const Field=preload("res://src/competition.gd")
const Run=Field.Run
const Profile=preload("res://src/profile.gd")
var count=0
var failed=0

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size():
		batch(args[0],int(args[1]) if args.size()>1 else 2000,int(args[2]) if args.size()>2 else 0)
	else:
		for length in Run.LENGTHS:
			batch("solo",length)
			batch("pulse",length)
		for model in [3,6,8]: batch("pulse",2000,model)
		for style in ["cruise","chase","gas","hold","attack","roamgas","free","random","tour"]:
			batch(style)
		if count!=1471: failed+=1
	print("Review drives ",count,", failures ",failed)
	quit(int(failed>0 or count==0))

func batch(style,length=2000,model=0):
	for route in 8:
		if route==5 and (length!=2000 or style in ["solo","chase","cruise","random"]): continue
		if style=="tour" and route!=5: continue
		for tier in 5:
			if style=="random" and tier>=3: continue
			var opts=Profile.DEFAULTS.duplicate()
			opts.length_m=length
			opts.cruise=style=="cruise"
			opts.assist=style=="tour"
			var seed_id=(311226 if model==0 else 401226+model*10000)+route*100+tier
			if style in ["gas","pulse","hold","attack"]:
				for skill in 3:
					race(Field.new(opts,tier,route,9000,seed_id,model,skill,1,false),style)
			else:
				var free=style in ["roamgas","free","random","tour"]
				var car=(tier*3+route)%9 if style=="random" else model
				var r=Run.new(opts,tier,route,free,9000,seed_id,car)
				if style=="random":
					r.random_drive=true
					r.start=0
				road(r,style,seed_id)

func pickup(r,goal):
	var best=INF
	for item in r.pickups.nearby:
		if item.at.y>r.distance+1. and item.at.y<best:
			best=item.at.y
			goal=item.at.x
	return goal

func race(f,style):
	var r=f.cars[0]
	var goal=r.x
	var lane_change=false
	var steering=0
	for tick in 21000:
		if style=="attack" and tick%9==0 and r.nose()>130.:
			goal=pickup(r,goal)
			for rival in f.cars.slice(1):
				if rival.finished or rival.recovery: continue
				if absf(f.delta(r,rival))<15. and rival.x>=minf(goal,r.x)-1.95 and rival.x<=maxf(goal,r.x)+1.95:
					goal=r.x
		var turn=signf(goal-r.x) if style=="attack" and absf(goal-r.x)>.18 else 0.
		var t=tick-180
		var boost=style=="hold" or (style in ["pulse","attack"] and t>=240 and (t-240)%1500<300)
		f.step(t>=12,false,turn,false,boost)
		if turn: steering+=1
		r.events.clear()
		for i in range(1,4):
			if f.brains[i].lane!=f.grid.find(i): lane_change=true
		if f.closed: break
	var place=f.rank
	for tick in 5000:
		if f.cars[f.order.back()].finished: break
		f.step(false,false,0.,false,false)
	if not r.finished or not f.cars[f.order[1]].finished: failed+=1
	var gap=f.cars[f.order[1]].finish_us-f.cars[f.order[0]].finish_us
	count+=1
	print("R,",style,",",r.route,",",r.level+1,",",r.model,",",f.race_seed,",",f.difficulty,",",r.finish_m,",",place,",",r.finish_us,",",gap,",",r.stats.hits,",",r.pickups.count,",",steering,",",int(lane_change))

func road(r,style,seed_id):
	var active=style in ["free","random","chase","tour"]
	var seconds=300 if style=="tour" else 120
	var goal=r.x
	var repairs=0
	var steering=0
	for tick in 36000:
		if active and not r.tour and tick%9==0:
			goal=pickup(r,goal)
			for other in r.traffic:
				if other.d>0 and other.d<maxf(25.,r.speed*.38) and absf(goal-other.x)<2.25:
					goal=-1.75 if other.x< -3.5 else -5.25
		var turn=signf(goal-r.x) if active and absf(goal-r.x)>.18 else 0.
		if r.tour and active and not r.tour.crossing and (r.level<2 or style=="tour"):
			var pos=r.tour.pos
			var ahead=angle_difference(r.tour.angle(pos),r.tour.connector(pos))*pos.length()
			if ahead>8 and ahead<11: turn=-1 if pos.length()>350 else 1
		r.step(style!="cruise",false,turn,false,active and r.elapsed>=240 and (r.elapsed-240)%1500<300)
		if "hit" in r.events: repairs+=1
		if turn: steering+=1
		r.events.clear()
		if r.finished or (r.roam and r.elapsed>=seconds*60): break
	if not r.roam and not r.finished: failed+=1
	count+=1
	print("S,",style,",",r.route,",",r.level+1,",",r.model,",",seed_id,",",r.finish_m,",",r.elapsed,",",r.stats.hits,",",repairs,",",r.pickups.count,",",r.score(),",",steering,",",r.tour.gates if r.tour else 0,",",r.tour.found.size() if r.tour else 0,",",r.tour.seen.size() if r.tour else 0)
