shader_type spatial;
render_mode cull_disabled;
uniform bool lake=false;
uniform bool shore=false;
uniform sampler2D ripples : repeat_enable,filter_linear_mipmap;
varying vec2 local;
void vertex(){local=VERTEX.xz;}
void fragment(){
	// Both texture layers repeat exactly over the 20 m section boundary.
	vec2 a=texture(ripples,local*.1+TIME*vec2(.029,.011)).rg-.5;
	vec2 b=texture(ripples,local*.35+TIME*vec2(-.054,.007)).gr-.5;
	float swell=sin(local.y*PI*.4+sin(1.2*local.x+TIME));
	float crest=sin(local.x*1.2+swell*.7+TIME);
	float deep=shore?smoothstep(-30.,-13.,local.x):1.;
	vec3 blue=lake?vec3(.019,.137,.153):vec3(.012,.16,.255);
	ALBEDO=mix(vec3(.076,.52,.49),blue,deep);
	float foam=smoothstep(.45,.94,crest*.5+(a.x+b.y)*.7);
	ALBEDO+=vec3(.72,.88,.84)*foam*(1.-deep)*.77;
	vec3 ripple=vec3((a.x+b.y)*.14+.021*crest,0.,(b.x+a.y)*.104+.032*swell);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*ripple);
	float rim=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),4.);
	ALBEDO=mix(ALBEDO,vec3(.42,.58,.67),rim*.46);
	SPECULAR=.32+.18*rim;
	ROUGHNESS=.097+.058*abs(a.y-b.x)+foam*.21;
}
