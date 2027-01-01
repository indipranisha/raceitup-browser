extends RefCounted

const VALUE = 100
const SPACING = 100
const NAMES = ["Shell","Apple","Pine","Prism","Snowflake","Globe","Toffee","Mini car"]
var racing=false
var seed_value
var count = 0
var last_tick = -1000
var nearby = []
var cell = -1
var claimed = {}
var random = RandomNumberGenerator.new()

func _init(seed_number):
	seed_value = seed_number ^ 0x52414345

# Shuffle an entire kilometre with a private RNG. Every lane gets pickups,
# and revisiting a stretch reconstructs the same layout without affecting traffic.
func placement(index,route):
	var lanes=[0,0,0,1,1,1,2,2,3,3]
	var slot=index%lanes.size()
	random.seed=hash([seed_value,route,index-slot])
	for i in range(lanes.size()-1,0,-1):
		var j=random.randi_range(0,i)
		var temp=lanes[i]
		lanes[i]=lanes[j]
		lanes[j]=temp
	random.seed=hash([seed_value,route,index])
	var lane=exit_lane(route,index) if racing and index>=2 else lanes[slot]
	return Vector2(lane*3.5-5.25,index*SPACING+random.randf_range(42.,82.))

# Entry pairs give a driver time to settle after a pass. The following
# souvenir chain marks the fast line. Lanes are numbered from the left.
const LINES=[
	[0,1,2,3,2,1], [1,0,1,2,3,2], [0,1,2,1,2,1], [3,2,1,0,1,2],
	[1,0,1,2,1,2], [0,1,2,3,2,1], [2,1,0,1,2,3], [0,1,2,3,2,1]
]
const CHAIN=[3,4,2,3,4,3,2,3]

static func line_lane(route,index):
	var line=LINES[route]
	return line[floori(maxi(0,index-2)/float(CHAIN[route]))%line.size()]

# Mirror the line for half the seeds. All four cars and the HUD use
# the same side, including when the player rematches the original grid.
func exit_lane(route,index):
	var lane=line_lane(route,index)
	return 3-lane if seed_value & 1 else lane

func refresh(r):
	var progress = r.path if r.tour and r.entrant<0 else r.distance
	var index = floori(progress/SPACING)
	if index==cell: return
	cell=index
	nearby.clear()
	if r.tour and r.entrant<0:
		# The player can take either ring or any connector. Project the next
		# globe onto the road being driven at the start of this interval.
		var p=placement(index,r.route)
		nearby.append({"id":index,"at":r.tour.ahead_on_road(p.y-progress,p.x)})
		return
	for i in range(maxi(0,cell-1),cell+3):
		if claimed.has(i): continue
		var p=placement(i,r.route)
		if r.tour and r.entrant>=0 and i>=26: continue
		if r.roam or p.y<r.finish_m:
			nearby.append({"id":i,"at":p})

func advance(r):
	refresh(r)
	if r.recovery: return
	var a=r.tour.before if r.tour and r.entrant<0 else Vector2(r.prev_x,r.prev_distance)
	var b=r.tour.pos if r.tour and r.entrant<0 else Vector2(r.x,r.distance)
	if a==b or r.speed<=0: return
	for item in nearby:
		var closest=Geometry2D.get_closest_point_to_segment(item.at,a,b)
		if closest.distance_squared_to(item.at)>1.6*1.6: continue
		if not r.tour or r.entrant>=0: claimed[item.id]=true
		nearby.erase(item)
		count+=1
		last_tick=r.elapsed
		r.events.append("stamp")
		break
