extends RefCounted
const UI=preload("ui.gd")

static func show_menu(main,message=""):
	var ui=main.ui
	var ads=main.world.ads
	main.screen("posters",main.settings)
	ui.heading("My posters",main.settings)
	ui.panel(53,108,1174,568,UI.NAVY)
	ui.text("My pictures   %d / 10"%ads.gallery.size(),86,129,405,45,26,UI.WHITE,0)
	ui.text("Pictures stay in this browser",467,129,410,45,18,"#aaefff")
	ui.button("Add pictures",920,125,264,51,choose.bind(main),UI.GREEN,"",22).disabled=ads.gallery.size()>=10
	for i in 10:
		var x=88+i%5*224
		var y=192+i/5*116
		var filled=i<ads.gallery.size()
		var name=ads.gallery[i] if filled else ""
		var b=ui.button("" if filled else "+",x,y,206,104,remove.bind(main,name) if filled else choose.bind(main),"#24517b","",34)
		if filled:
			thumbnail(ui,ads.images[name],x+5,y+4,196,96)
			b.tooltip_text="Remove a local copy"
	ui.text("Optional posters     ·     %d selected"%ads.enabled.size(),88,426,1100,45,21,UI.WHITE,0)
	for i in ads.TITLES.size():
		var x=88+i*186
		var active=ads.enabled.has(i)
		ui.button("",x,482,171,117,toggle.bind(main,i),UI.GREEN if active else "#29486b")
		thumbnail(ui,ads.material(i,false).albedo_texture,x+8,488,155,77)
		var label=ui.text(ads.TITLES[i]+("   ON" if active else "   OFF"),x,565,171,29,15)
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var summary="%d in rotation. Tap an uploaded picture to remove it."%ads.selected.size()
	if ads.selected.is_empty(): summary="Turn on a poster or add a picture to see it on the road."
	ui.text(message if message else summary,80,610,875,46,18,"#b5e8f7",0)
	ui.button("Done",968,610,211,46,main.settings,UI.BLUE,"",20)

static func thumbnail(ui,texture,x,y,w,h):
	var pic=TextureRect.new()
	pic.texture=texture
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.place(pic,x,y,w,h)

static func choose(main):
	if OS.has_feature("web"):
		preload("browser_upload.gd").choose(main,func(path):
			var message=main.world.ads.import_picture(path)
			main.world.ads.refresh(main.profile)
			main.profile.save()
			show_menu(main,message),10)
		return
	var dialog=FileDialog.new()
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILES
	dialog.filters=PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp ; Pictures"])
	dialog.use_native_dialog=true
	main.add_child(dialog)
	dialog.files_selected.connect(func(paths):
		var msg=""
		for path in paths:
			var err=main.world.ads.import_picture(path)
			if err: msg=err
		main.world.ads.refresh(main.profile)
		show_menu(main,msg)
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered_ratio(0.7)

static func toggle(main,id):
	var items=main.world.ads.enabled
	if items.has(id): items.erase(id)
	else: items.append(id)
	main.profile.save()
	main.world.ads.refresh(main.profile)
	show_menu(main,main.profile.warning)

static func remove(main,name):
	var ads=main.world.ads
	main.screen("remove_poster",show_menu.bind(main))
	main.ui.heading("Remove this poster?",show_menu.bind(main))
	thumbnail(main.ui,ads.images[name],260,126,760,320)
	main.ui.text("Your original picture will stay where it is.",116,456,1048,60,24)
	main.ui.button("Keep",244,542,365,84,show_menu.bind(main),UI.BLUE)
	main.ui.button("Remove",664,542,365,84,func():
		var err=DirAccess.remove_absolute(ads.directory.path_join(name))
		ads.refresh(main.profile)
		show_menu(main,"" if err==OK else "Could not remove the copy")
	,UI.RED)
