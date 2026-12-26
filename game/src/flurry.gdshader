shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Flakes are anchored to each section. The game clock stops on impact or pause.
uniform float phase;
uniform float light;
void vertex(){
	float t=phase*TAU/12.+COLOR.r*TAU;
	vec3 p=VERTEX;
	p.x+=sin(t)*.56+.22*sin(t*2.);
	p.y=mod(p.y-phase*1.5,9.);
	p.z+=cos(t)*.4;
	float width=.017+.029*COLOR.g;
	vec3 eye=(MODELVIEW_MATRIX*vec4(p,1.)).xyz;
	width*=smoothstep(2.,7.,-eye.z)*(1.-smoothstep(24.,56.,-eye.z));
	VERTEX=p+mat3(inverse(MODELVIEW_MATRIX))*vec3((UV-.5)*width,0.);
}
void fragment(){
	ALBEDO=vec3(.77,.87,1.)*(.43+light*.72);
	ALPHA=.76*(1.-smoothstep(.09,.49,length(UV-.5)));
}
