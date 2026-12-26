shader_type spatial;
render_mode cull_disabled;
varying vec2 local;
void vertex(){local=VERTEX.xz;}
void fragment(){
	vec2 p=local;
	float wave=sin(p.y*PI*0.4+sin(1.2*p.x+TIME))*0.033+sin(p.y*PI*1.4+p.x*0.91+TIME*1.4)*0.025;
	float crest=sin(p.x*1.2+wave*24.0+TIME);
	ALBEDO=mix(vec3(0.10,0.53,0.57),vec3(0.04,0.22,0.32),smoothstep(-24.0,16.0,p.x));
	ALBEDO+=vec3(0.1,0.23,0.21)*smoothstep(0.74,1.0,crest)*0.42;
	NORMAL=normalize(NORMAL+vec3(wave,0.0,crest*0.019));
	ROUGHNESS=0.18;
}
