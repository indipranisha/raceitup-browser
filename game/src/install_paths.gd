extends RefCounted

static func program():
	var exe=OS.get_executable_path()
	if OS.get_name()=="macOS":
		return exe.get_base_dir().get_base_dir().get_base_dir()
	return exe

static func folder():
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://../.player").simplify_path()
	var parent=program().get_base_dir()
	# A user may move the app alone into a general Applications directory.
	if parent.get_file().to_lower()!="raceitup":
		return parent.path_join("RaceItUp")
	return parent

static func data_dir():
	if OS.has_feature("web"): return "user://Data"
	return folder().path_join("Data")
