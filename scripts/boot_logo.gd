extends SceneTree

# The browser loader and Godot's pre-scene splash both use this image.
func _initialize():
	var logo=Image.load_from_file(ProjectSettings.globalize_path("res://assets/wordmark.png"))
	if not logo or logo.is_empty():
		quit(1)
		return
	logo=logo.get_region(logo.get_used_rect())
	logo.resize(1076,roundi(1076.0*logo.get_height()/logo.get_width()),Image.INTERPOLATE_LANCZOS)
	var splash=Image.create(2560,1440,false,Image.FORMAT_RGBA8)
	splash.blit_rect(logo,Rect2i(Vector2i.ZERO,logo.get_size()),(splash.get_size()-logo.get_size())/2)
	# Center the label below the U, beside the descender of the p.
	var font=FontFile.new()
	if font.load_dynamic_font("res://assets/russo.ttf")!=OK:
		quit(1)
		return
	var version="V "+str(ProjectSettings.get_setting("application/config/version"))
	draw_version(splash,font,version,Vector2i(1588,816),40)
	quit(int(splash.save_png("res://assets/boot.png")!=OK))

# Headless exports have no viewport to render a Label. Use the font atlas directly.
func draw_version(splash:Image,font:FontFile,version:String,baseline:Vector2i,size:int):
	while font.get_string_size(version,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>158 and size>12:
		size-=1
	var pen=baseline
	pen.x-=roundi(font.get_string_size(version,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2)
	var key=Vector2i(size,0)
	for ch in version:
		var glyph=font.get_glyph_index(size,ch.unicode_at(0),0)
		font.render_glyph(0,key,glyph)
		var atlas=font.get_glyph_texture_idx(0,key,glyph)
		if atlas>=0:
			var source=Rect2i(font.get_glyph_uv_rect(0,key,glyph))
			var offset=Vector2i(font.get_glyph_offset(0,key,glyph))
			var bitmap=font.get_texture_image(0,key,atlas).get_region(source)
			bitmap.convert(splash.get_format())
			splash.blend_rect(bitmap,Rect2i(Vector2i.ZERO,bitmap.get_size()),pen+offset)
		pen.x+=roundi(font.get_glyph_advance(0,size,glyph).x)
