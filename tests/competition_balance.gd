extends SceneTree
# Batch reference drives. Run with -- shard shard_count samples_per_map [seed_offset].
# Use 2500 per map for the complete protocol. This is a synthetic control
# benchmark, not a substitute for the opt-in human pilot described in the scope.
const Field=preload("res://src/competition.gd")
const Profile=preload("res://src/profile.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	var n=int(args[2])
	var cap=int(args[4]) if args.size()>4 else Field.Run.FULL_SPEED
	var throttle_only=args.size()>5 and args[5]=="throttle"
	if cap not in Field.Run.LIMITS or n<1 or int(args[1])<=0 or int(args[0])<0 or int(args[0])>=int(args[1]):
		printerr("Invalid speed cap, trial count or shard")
		quit(2)
		return
	# Rotate map assignment between workers so no single process has
	# to run all World Tour laps. Keep the original seed for every case.
	for job in range(int(args[0]),8*n,int(args[1])):
		var trial=floori(job/8.)
		var map=(job+floori(trial/4.))%8
		var idx=trial*8+map
		var seed_value=10000+idx+(int(args[3]) if args.size()>3 else 0)
		var settings=Profile.DEFAULTS.duplicate()
		settings.limit=cap
		settings.length_m=Field.Run.LENGTHS[(trial+map)%4]
		var tier=(floori(trial/5.)+map)%5
		var model=(trial+map*2)%9
		for skill in 3:
			var field=Field.new(settings,tier,map,8000,seed_value,model,skill,0,false)
			var player=field.cars[0]
			var rng=RandomNumberGenerator.new()
			rng.seed=seed_value+1234
			var slot=(trial+floori(trial/4.)+map)%4+1
			while field.rank!=slot:
				field=Field.new(settings,tier,map,8000,rng.randi(),model,skill,0,false)
				player=field.cars[0]
			var delay=rng.randi_range(8,54)
			var boost_at=rng.randi_range(105,550)
			var period=rng.randi_range(1510,2010)
			var burst=rng.randi_range(190,300)
			var goal=player.x
			var cooldown=0
			var limit=27000 if cap==Field.Run.FULL_SPEED else 48000
			for tick in limit:
				if not throttle_only and tick%12==0 and tick>=cooldown:
					for q in field.cars:
						var d=field.delta(player,q)
						if q!=player and not q.finished and not q.recovery and d>0 and d<36 and absf(q.x-player.x)<2.3 and q.speed<player.speed:
							var lane=clampi(roundi((player.x+5.25)/3.5),0,3)
							var change=1 if lane==0 or (lane<3 and rng.randf()<.5) else -1
							goal=Field.Run.LANES[lane+change]
							cooldown=tick+120
							break
				var turn=signf(goal-player.x) if absf(goal-player.x)>.25 else 0.
				field.step(tick>=180+delay,false,turn,false,not throttle_only and tick>=180+boost_at and (tick-180-boost_at)%period<burst)
				player.events.clear()
				if field.closed: break
			print("TRIAL,",map,",",skill,",",tier,",",model,",",slot,",",player.race_result.seed,",",field.rank if field.closed else 0,",",player.finish_us,",",player.race_result.get("tie",0),",",player.stats.hits,",",roundi(player.finish_m),",",settings.limit,",",int(throttle_only),",",field.cars.slice(1).reduce(func(total,r):return total+r.stats.hits,0))
	quit()
