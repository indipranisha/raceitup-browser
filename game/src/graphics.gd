extends RefCounted
# Track frame time over multi-second windows. Ignore setup and isolated OS stalls.
const NAMES = ["Auto","Low","Balanced","High"]
var device = ""
var tier = 3
var automatic = true
var seconds = 0.0
var frames = 0
var settling = 1.5
var slow = 0
var fast = 0
var ceiling = 3
var fps = 0.0
var economy=false
var mirror_elapsed = 0.0
var mirror_due = true

func configure(preset,adapter):
	economy=false
	device = adapter
	automatic = preset==0
	var name = device.to_lower()
	var software = name.is_empty() or "llvmpipe" in name or "swiftshader" in name or "basic render" in name
	var modest = "intel" in name or "vega" in name or "radeon graphics" in name
	ceiling = 1 if software else 3
	tier = mini(ceiling,2 if modest else 3) if automatic else int(preset)
	if OS.has_feature("web"):
		# Auto must keep the lower software-renderer limit after recovery.
		ceiling=mini(ceiling,2)
		tier=mini(tier,2)
	reset_sample()

func reset_sample():
	settling = 1.5
	frames = 0
	seconds = 0
	slow = 0
	fast = 0
	mirror_elapsed = 0.0
	mirror_due = true

func sample(dt):
	if dt<=0: return false
	if settling>0:
		settling-=dt
		return false
	seconds += minf(dt,0.25)
	frames += 1
	if seconds<2.0: return false
	fps=frames/seconds
	frames=0
	seconds=0
	if not automatic: return false
	slow = slow+1 if fps<48 else 0
	fast = fast+1 if fps>=58 else 0
	# Keep the HUD full resolution. Only scale the 3D pass after sustained
	# pressure at Low. Use a long recovery window to avoid oscillation.
	if tier==1:
		if not economy and fps<34 and slow>=2:
			economy=true
			reset_sample()
			return true
		if economy and fast>=8:
			economy=false
			reset_sample()
			return true
	var before=tier
	if slow>=2 and tier>1:
		# Don't oscillate when a higher setting has already proved too expensive.
		tier-=1
		ceiling=tier
	elif fast>=5 and tier<ceiling:
		tier+=1
	if before==tier: return false
	reset_sample()
	return true

func mirror_tick(dt):
	var interval = 1./(15 if economy else [0,20,30,60][tier])
	mirror_elapsed+=dt
	mirror_due = mirror_elapsed+0.00001>=interval or dt==0
	if mirror_due: mirror_elapsed=maxf(0.0,mirror_elapsed-interval) if dt<interval else 0.0
	return mirror_due
