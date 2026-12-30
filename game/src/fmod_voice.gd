extends Node
# FMOD Core channels for the original PCM bank. A stream has one playback
# cursor, so each simultaneous engine / wind loop gets its own cache entry.
var mixer
var stream
var channel
var cursor=""
var muted=false
var end=0
var pitch_scale=1.0:
	set(value):
		if pitch_scale==value: return
		pitch_scale=value
		if playing: channel.set_pitch(value)
var volume_db=-80.0:
	set(value):
		if volume_db==value: return
		volume_db=value
		apply_gain()
var playing:bool:
	get: return channel!=null and (not end or Time.get_ticks_msec()<end) and channel.is_valid()

func apply_gain():
	if playing: channel.set_volume(0.0 if muted or volume_db<=-80 else db_to_linear(volume_db))

func play():
	stop()
	var key=mixer.bank.find_key(stream)
	var loop=stream.loop_mode!=AudioStreamWAV.LOOP_DISABLED
	var tag=key+cursor if loop else key
	var path=mixer.cache.path_join(tag+".wav")
	if not mixer.loaded.has(path):
		if stream.save_to_wav(path)!=OK: return false
		var file=mixer.server.load_file_as_music(path) if loop else mixer.server.load_file_as_sound(path)
		if file==null: return false
		mixer.loaded[path]=file
	channel=mixer.server.create_sound_instance(path)
	if not channel or not channel.is_valid(): return false
	channel.set_pitch(pitch_scale)
	channel.set_volume(0.0 if muted or volume_db<=-80 else db_to_linear(volume_db))
	end=0 if loop else Time.get_ticks_msec()+maxi(1,int(stream.get_length()*1000/pitch_scale)-15)
	channel.play()
	set_process(not loop)
	return true

func _process(_dt):
	if not playing:
		channel=null
		queue_free()

func stop():
	if playing: channel.stop()
	channel=null

func _exit_tree():
	stop()
