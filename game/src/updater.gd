extends Node
# Only the signed version and a platform-specific hash are supplied remotely.
# Neither arbitrary URLs nor installation commands come from the network.
const Paths=preload("install_paths.gd")
const RELEASES="https://github.com/indipranisha/RaceItUp/releases/"
const FEED=RELEASES+"latest/download/RaceItUp-update.json"
const PACKAGES={"macOS":"RaceItUp-macOS.zip","Windows":"RaceItUp-Setup.exe","Linux":"RaceItUp-Linux-x86_64.tar.gz"}
const LIMIT=1073741824
var current=ProjectSettings.get_setting("application/config/version")
var platform=OS.get_name()
var state="idle"
var message=""
var offer={}
var http=HTTPRequest.new()
var folder=Paths.data_dir().path_join("Update")
var download=""
var worker=0
var poll_age=0.0
const POLL_SECONDS=300.0
const RETRY_SECONDS=20.0
var last_check=-1000000
var failures=0
var retry_after=0
var running=false
signal changed
signal restart

func _ready():
	add_child(http)
	http.use_threads=true
	http.max_redirects=5
	http.request_completed.connect(received)
	set_process(false)

static func version_parts(v):
	if not v is String or v.length()>20: return []
	var parts=v.split(".",true)
	if parts.size()!=3: return []
	var numbers=[]
	for part in parts:
		if part.length()>6 or not part.is_valid_int() or part.to_int()<0 or str(part.to_int())!=part: return []
		numbers.append(part.to_int())
	return numbers

static func newer(a,b):
	var x=version_parts(a)
	var y=version_parts(b)
	if x.is_empty() or y.is_empty(): return false
	for i in 3:
		if x[i]!=y[i]: return x[i]>y[i]
	return false

static func verified(bytes,os):
	if bytes.size()>16384 or not PACKAGES.has(os): return {}
	var obj=JSON.new()
	if obj.parse(bytes.get_string_from_utf8())!=OK: return {}
	var env=obj.data
	if not env is Dictionary or not env.get("body") is String or not env.get("signature") is String: return {}
	var key=CryptoKey.new()
	if key.load_from_string(FileAccess.get_file_as_string("res://assets/update-key.txt"),true)!=OK: return {}
	var digest=env.body.sha256_buffer()
	var signature=Marshalls.base64_to_raw(env.signature)
	if signature.size()!=384 or not Crypto.new().verify(HashingContext.HASH_SHA256,digest,signature,key): return {}
	if obj.parse(env.body)!=OK: return {}
	var payload=obj.data
	if not payload is Dictionary or version_parts(payload.get("version")).is_empty() or not payload.get("packages") is Dictionary: return {}
	var asset=PACKAGES[os]
	var meta=payload.packages.get(asset)
	if not meta is Dictionary or not meta.get("size") is float or meta.size<1 or meta.size>LIMIT or meta.size!=floor(meta.size): return {}
	var sha=meta.get("sha256")
	if not sha is String or sha.length()!=64 or not sha.is_valid_hex_number(false): return {}
	return {"version":payload.version,"name":asset,"bytes":int(meta.size),"hash":sha}

func transition(next,detail=""):
	if state=="checking":
		if next=="error": failures=mini(failures+1,5)
		else: failures=0
		retry_after=Time.get_ticks_msec()+int(1000*(minf(POLL_SECONDS,RETRY_SECONDS*pow(2,failures-1)) if failures else POLL_SECONDS))
	state=next
	message=detail
	changed.emit()

func start():
	running=true
	set_process(true)
	if platform=="Windows":
		# The installer cannot delete itself until its last handle is closed.
		var previous=folder.path_join(PACKAGES.Windows)
		if FileAccess.file_exists(previous): DirAccess.remove_absolute(previous)
	if FileAccess.file_exists(folder.path_join("result.txt")):
		DirAccess.remove_absolute(folder.path_join("result.txt"))
		retry_after=Time.get_ticks_msec()+20000
		transition("error","The last update did not finish. Please try again.")
		return
	check()

func check():
	if state in ["checking","downloading","installing","restarting"]: return
	last_check=Time.get_ticks_msec()
	http.download_file=""
	http.body_size_limit=16384
	http.timeout=18
	transition("checking","Checking for updates…")
	if http.request(FEED+"?check="+str(int(Time.get_unix_time_from_system()/60)),["Cache-Control: no-cache"])!=OK:
		transition("error","Could not reach GitHub. Try again later.")

func received(result,code,_headers,body):
	var ok=result==HTTPRequest.RESULT_SUCCESS and code==200
	if state=="checking":
		if not ok:
			transition("error","Could not reach the release. You can keep playing.")
			return
		var info=verified(body,platform)
		if not info:
			transition("error","Update details could not be verified.")
			return
		offer=info if newer(info.version,current) else {}
		if offer: transition("available","Version "+offer.version+" is ready.")
		else: transition("current","You have the latest version.")
	elif state=="downloading":
		http.download_file=""
		if not ok or not matches(download,offer):
			discard()
			transition("error","Download failed or did not match the release.")
			return
		install()

static func matches(path,details):
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()!=details.bytes: return false
	file.close()
	return FileAccess.get_sha256(path)==details.hash

func discard():
	if download and FileAccess.file_exists(download): DirAccess.remove_absolute(download)

func cancel():
	if state!="downloading": return
	http.cancel_request()
	http.download_file=""
	discard()
	transition("available","Version "+offer.version+" is ready.")

func confirm(profile):
	if state!="available" or not offer or not newer(offer.version,current): return
	if OS.has_feature("editor"):
		transition("error","Use an installed copy to update the game.")
		return
	if not profile.save() or DirAccess.make_dir_recursive_absolute(folder)!=OK:
		transition("error","Cannot save here. Move the game to a writable folder.")
		return
	if platform=="Windows" and Paths.program().to_lower()!=(OS.get_environment("LOCALAPPDATA")+"/Programs/RaceItUp/RaceItUp.exe").replace("\\","/").to_lower():
		transition("error","Run the Windows setup first to enable updates.")
		return
	download=folder.path_join(offer.name)
	discard()
	http.body_size_limit=offer.bytes
	http.timeout=1800
	http.download_file=download
	transition("downloading","Downloading version "+offer.version)
	if http.request(RELEASES+"download/v"+offer.version+"/"+offer.name)!=OK:
		transition("error","Could not start the download.")

func install():
	var pid=str(OS.get_process_id())
	var note=folder.path_join("result.txt")
	if FileAccess.file_exists(note): DirAccess.remove_absolute(note)
	if platform=="Windows":
		worker=OS.create_process(download,["/S","/UPDATEPID="+pid])
	else:
		var script=FileAccess.get_file_as_string("res://src/install_update.sh")
		if script:
			worker=OS.create_process("/bin/sh",["-c",script,"raceitup-update",pid,Paths.program(),download,offer.hash])
	if worker<=0:
		transition("error","Could not start the installer.")
		return
	poll_age=0.0
	transition("installing","Preparing the update…")

func refresh_if_due(focused=false):
	if not running or state not in ["current","error","idle","available"]: return
	var now=Time.get_ticks_msec()
	if now>=retry_after or (focused and now-last_check>=30000):
		check()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_IN: refresh_if_due(true)

func _process(delta):
	if not running: return
	refresh_if_due()
	if state!="installing": return
	poll_age+=delta
	if poll_age<0.15: return
	poll_age=0.0
	var note=folder.path_join("result.txt")
	if FileAccess.file_exists(note) and FileAccess.get_file_as_string(note)=="ready":
		transition("restarting","Restarting RaceItUp…")
		restart.emit()
	elif not OS.is_process_running(worker):
		transition("error","Installation failed. Your game is unchanged.")
