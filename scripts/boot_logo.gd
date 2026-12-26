extends SceneTree
# Preserve the same transparent splash geometry as the desktop edition.
func _initialize():
	var logo=Image.load_from_file("res://assets/wordmark.png")
	if not logo or logo.is_empty():
		quit(1)
		return
	logo=logo.get_region(logo.get_used_rect())
	logo.resize(1076,roundi(1076.0*logo.get_height()/logo.get_width()),Image.INTERPOLATE_LANCZOS)
	var splash=Image.create(2560,1440,false,Image.FORMAT_RGBA8)
	splash.blit_rect(logo,Rect2i(Vector2i.ZERO,logo.get_size()),(splash.get_size()-logo.get_size())/2)
	quit(int(splash.save_png("res://assets/boot.png")!=OK))
