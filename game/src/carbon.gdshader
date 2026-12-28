shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){
	local=VERTEX;
}
void fragment(){
	// Diagonal two-over-two twill. Fade into graphite beyond the pixel limit.
	vec2 t=vec2(local.x,local.y+.35*local.z)*228.;
	float fade=1.-smoothstep(.3,1.1,max(fwidth(t.x),fwidth(t.y)));
	float cross_thread=step(.5,fract((floor(t.x)+floor(t.y))*.25));
	float rib=sin(3.14159*fract(mix(t.x,t.y,cross_thread)));
	float weave=mix(.5,rib*(.37+.63*cross_thread),fade);
	ALBEDO=vec3(.065,.075,.085)+vec3(.052,.057,.064)*weave;
	ROUGHNESS=.38-.18*weave;
	METALLIC=.37;
	CLEARCOAT=.4;
	CLEARCOAT_ROUGHNESS=.16;
}
