extends RefCounted
# Physical half extents in metres. The shell, cameras and swept contact share these.
const LENGTH=[2.04,2.29,2.66,2.34,2.56,2.39,2.72,2.32,2.26]
const WIDTH=[0.893,0.985,1.015,0.96,0.992,1.00,1.01,.85,.895]
const HEIGHT=[1.57,1.85,1.89,1.47,1.98,1.29,1.10,1.505,1.635]
const HOOD=[1.008,1.21,1.32,0.984,1.16,.86,.46,.94,1.06]
const FILES=["blue-hatchback-car","blue-suv","blue-pickup-truck","blue-sedan-car","blue-minivan","gt","formula","scala","creta"]
# Axle centres as fractions of the half length, followed by the tyre radius.
const AXLES=[Vector3(-0.586,0.672,0.342),Vector3(-0.61,0.588,0.411),Vector3(-0.665,0.563,0.435),Vector3(-0.62,0.553,0.35),Vector3(-0.597,0.578,0.396),
	Vector3(-1.39/2.39,1.35/2.39,.349),Vector3(-1.68/2.72,1.56/2.72,.365),
	Vector3(-1.31/2.32,1.29/2.32,.312),Vector3(-1.32/2.26,1.29/2.26,.345)]
const STEER_YAW=0.11

# Coastal sweep, rolling hills, forest switchbacks, town slalom,
# mountain approach, ring (unused), candy chicane and long garage straights.
const BENDS=[72.,64.,48.,53.,66.,58.,46.,82.]
const SWEEPS=[130.,95.,114.,87.,146.,103.,105.,148.]
const WIDTHS=[7.,9.,6.,9.,15.,14.5,8.,16.]

static func curve(s,route):
	return sin(s/BENDS[route])*WIDTHS[route]+sin(s/SWEEPS[route])*9.

static func curvature(s,route):
	var a=BENDS[route]
	var b=SWEEPS[route]
	return -sin(s/a)*WIDTHS[route]/(a*a)-sin(s/b)*9./(b*b)

static func heading(s,route):
	return Vector2(curve(s+1,route)-curve(s-1,route),2.0).normalized()

# Continuous separating-axis test. The road coordinate system has +Y forward.
# Clip the relative trajectory to the simultaneous overlap interval on all four axes.
static func sweep(a,b,forward,other,player_id,other_id):
	var side=forward.orthogonal()
	var across=other.orthogonal()
	var enter=0.0
	var leave=1.0
	for axis in [forward,side,other,across]:
		var radius=absf(axis.dot(forward))*LENGTH[player_id]+absf(axis.dot(side))*WIDTH[player_id]
		radius+=absf(axis.dot(other))*LENGTH[other_id]+absf(axis.dot(across))*WIDTH[other_id]
		var start=a.dot(axis)
		var step=(b-a).dot(axis)
		if absf(step)<0.000001:
			if absf(start)>radius: return -1.0
		else:
			var first=(-radius-start)/step
			var last=(radius-start)/step
			enter=maxf(enter,minf(first,last))
			leave=minf(leave,maxf(first,last))
			if enter>leave: return -1.0
	return enter

# Project both oriented boxes onto the other car's lateral axis.
static func side_span(forward,other,player_id,other_id):
	return WIDTH[other_id]+absf(forward.dot(other))*WIDTH[player_id]+absf(forward.cross(other))*LENGTH[player_id]+.012
