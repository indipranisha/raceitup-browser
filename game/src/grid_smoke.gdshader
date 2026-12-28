shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float age;
uniform float seed;
uniform vec3 light_tint : source_color;

float hash(vec2 p) {
	vec3 p3=fract(p.xyx*vec3(.1031,.1030,.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 uv) {
	vec2 i=floor(uv), f=fract(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=UV*2.-1.;
	vec2 q=p*2.3+vec2(seed,age*.95);
	mat2 turn=mat2(vec2(1.67,1.23),vec2(-1.23,1.67));
	float curl=noise(q+age*.38);
	q+=vec2(curl,-curl)*1.12;
	float billow=.51*noise(q)+.28*noise(turn*q-age)+.15*noise(turn*turn*q)+.06*noise(q*9.);
	float envelope=1.-smoothstep(.12,1.,length(p)+.46*(.47-billow));
	ALBEDO=light_tint*(.55+.34*billow+.24*(1.-UV.y));
	ALPHA=envelope*smoothstep(.16,.84,billow)*smoothstep(0.,.13,age)*(1.-smoothstep(.2,1.,age))*.71;
}
