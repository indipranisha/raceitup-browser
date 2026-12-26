extends SceneTree
# Bake the actual menu lettering into the PNG Godot needs before loading scenes.
# Run with --fixed-fps 60 --disable-render-loop --path game --script ../scripts/boot_logo.gd after importing fonts.
const UI=preload("res://src/ui.gd")

func _initialize():
	bake.call_deferred()

func bake():
	var canvas=SubViewport.new()
	canvas.size=Vector2i(3840,720)
	canvas.transparent_bg=true
	canvas.disable_3d=true
	root.add_child(canvas)
	canvas.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var ui=UI.new()
	canvas.add_child(ui)
	ui.title()
	# Rasterise large glyphs directly instead of magnifying a small font atlas.
	for label in ui.get_children():
		label.position*=3.
		label.size*=3.
		label.add_theme_font_size_override("font_size",3*label.get_theme_font_size("font_size"))
		label.add_theme_constant_override("outline_size",3*label.get_theme_constant("outline_size"))
	for i in 3:
		await process_frame
		RenderingServer.force_draw(false)
	var image=canvas.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var ink=image.get_used_rect()
	if ink.size.x<800 or ink.size.y<90 or not Rect2i(Vector2i.ONE,canvas.size-Vector2i(2,2)).encloses(ink):
		printerr("Invalid title bounds ",ink)
		quit(1)
		return
	# Transparent padding scales the logo to 42% of the reference width, even
	# on high-DPI displays. Keep the paint and outline in the original colours.
	var logo=image.get_region(ink)
	logo.resize(1076,roundi(1076.*ink.size.y/ink.size.x),Image.INTERPOLATE_LANCZOS)
	var splash=Image.create(2560,1440,false,Image.FORMAT_RGBA8)
	splash.blit_rect(logo,Rect2i(Vector2i.ZERO,logo.get_size()),(splash.get_size()-logo.get_size())/2)
	print("Centred RaceItUp title ",logo.get_size())
	quit(int(splash.save_png("res://assets/boot.png")!=OK))
