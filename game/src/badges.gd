extends RefCounted
const MOTIFS = ["Star","Bolt","Peak"]
const THEMES = ["Shield","Wings","Crest"]

static func layer(x,w,b,final=false):
	var vec = []
	for i in b.size():
		var a = b[i]
		for j in x.size(): a+=x[j]*w[j][i]
		vec.append(1.0/(1.0+exp(-a)) if final else tanh(a))
	return vec

static func generate(theme,motif,tint):
	var model = JSON.parse_string(FileAccess.get_file_as_string("res://assets/badges.json"))
	var z = model[0][theme*3+randi()%3].duplicate()
	for i in 3:
		z[i]=lerpf(z[i],model[0][theme*3+randi()%3][i],randf()*0.6)+randf_range(-0.13,0.13)
	var widths = layer(layer(z,model[1],model[2]),model[3],model[4],true)
	var path = ""
	for i in 7: path+="%.2f,%d "%[64+widths[i]*56,6+i*19]
	for i in range(6,-1,-1): path+="%.2f,%d "%[64-widths[i]*56,6+i*19]
	return compose(path,motif,tint)

static func builtin(theme,motif,tint):
	var paths=["16,9 112,9 108,82 64,121 20,82","5,23 64,35 123,23 105,71 64,112 23,71","64,5 118,34 118,94 64,123 10,94 10,34"]
	return compose(paths[theme],motif,tint)

static func compose(path,motif,tint):
	var symbols = ["64,28 73,49 96,51 78,67 83,91 64,78 45,91 50,67 32,51 55,49","62,29 89,29 70,55 85,55 46,96 57,66 43,66","29,75 58,37 69,54 78,44 101,75"]
	return '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><polygon points="'+path+'" fill="#'+tint+'" stroke="#fffcdf" stroke-width="6" stroke-linejoin="round"/><polygon points="'+symbols[motif]+'" fill="#ffffff" stroke="#142e52" stroke-width="4" stroke-linejoin="round"/></svg>'

static func render(svg):
	var img = Image.new()
	img.load_svg_from_string(svg,2)
	return Marshalls.raw_to_base64(img.save_png_to_buffer())
