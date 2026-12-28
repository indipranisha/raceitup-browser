shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform vec2 footprint;
uniform vec2 axles;
uniform float track;
void fragment(){
	vec2 p=abs(UV-.5)*2.0;
	vec2 m=p*footprint;
	float z=(UV.y-.5)*2.*footprint.y;
	float tread=length(vec2(m.x-track,min(abs(z-axles.x),abs(z-axles.y))*.78));
	float chassis=length(max(p-vec2(.39,.53),vec2(0.))*vec2(1.67,2.18));
	ALBEDO=vec3(.005,.006,.009);
	ALPHA=max(.89*(1.-smoothstep(.08,.34,tread)),.74*(1.-smoothstep(.1,1.,chassis)));
}
