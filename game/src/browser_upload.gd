extends Node
var callback
var receiver
var bridge

static func choose(parent,receive,max_mb):
	var picker=load("res://src/browser_upload.gd").new()
	parent.add_child(picker)
	picker.receiver=receive
	picker.callback=JavaScriptBridge.create_callback(picker.selected)
	picker.bridge=JavaScriptBridge.get_interface("raceitupUpload")
	picker.bridge.open(picker.callback,max_mb)

func selected(args):
	var name=str(args[0])
	if name.is_empty():
		queue_free()
		return
	var bytes=JavaScriptBridge.eval("window.raceitupUpload.bytes",true)
	var path="user://upload."+name.get_extension().to_lower()
	var file=FileAccess.open(path,FileAccess.WRITE)
	bridge.clear()
	if file:
		if bytes is PackedByteArray: file.store_buffer(bytes)
		var ok=bytes is PackedByteArray and file.get_error()==OK
		file.close()
		if ok and receiver.is_valid(): receiver.call(path)
		DirAccess.remove_absolute(path)
	queue_free()
