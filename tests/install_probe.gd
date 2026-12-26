extends SceneTree
# Only use in the disposable copy made by the desktop workflow.
func _initialize():
	var folder=load("res://src/install_paths.gd").data_dir()
	var allow=OS.get_environment("RACEITUP_TEST_DATA").replace("\\","/")
	if allow.is_empty() or folder.to_lower()!=allow.to_lower() or OS.has_feature("editor"):
		printerr("Refusing to change data outside the test installation: ",folder)
		quit(2)
		return
	var path=folder.path_join("profile.json")
	var first="--first" in OS.get_cmdline_user_args()
	var expected=OS.get_environment("PREVIOUS" if first else "CANDIDATE")
	if expected and ProjectSettings.get_setting("application/config/version")!=expected:
		quit(6)
		return
	if first==FileAccess.file_exists(path):
		printerr("Unexpected profile state on launch")
		quit(3)
		return
	var p=load("res://src/profile.gd").new()
	if first:
		p.data.stamps=[0,2,4]
		p.data.options.music=17
		p.data.cars[0].name="TEST"
		p.data.records={"demo":{"score":{"value":110,"hits":0,"metres":60,"car":"SUV","date":"QA"}}}
		if not p.save():
			quit(4)
			return
	var valid=p.data.stamps==[0,2,4] and p.data.options.music==17 and p.data.cars[0].name=="TEST" and p.data.records.get("demo",{}).get("score",{}).get("value")==110
	var drive=load("res://src/run.gd").new(p.data.options,4,0,true,0,42)
	drive.start=0
	for tick in 120: drive.step(true,false,0.0,false,true)
	valid=valid and drive.speed>40 and drive.boost
	print("Desktop save and drive probe: ",valid)
	quit(0 if valid else 5)
