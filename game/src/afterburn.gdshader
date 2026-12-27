shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power;
uniform float clock;
uniform float side;
float hash(vec2 q){
	vec3 p=fract(q.xyx*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise2(vec2 p){
	vec2 i=floor(p);
	vec2 u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),u.x),u.y);
}
void fragment(){
	float t=UV.y;
	float x=UV.x*2.-1.;
	float age=clock*14.+side*19.;
	vec2 flow=vec2(x*4.,t*4.-age);
	float n=noise2(flow)*.64+noise2(flow*2.83)*.36;
	float wobble=(noise2(vec2(t*3.-age*.43,side))-.5)*t*.37;
	float r=abs(x+wobble);
	float width=(.21+.29*sin(t*3.14))*(1.-.87*t);
	// A train of pressure cells in the blue jet opens into a turbulent tail.
	float cell=pow(.5+.5*cos(t*46.-1.7*n),3.)*(1.-smoothstep(.08,.61,t));
	width*=.86+.31*cell;
	float edge=r/max(.02,width)+(.5-n)*(.25+1.55*t);
	float gas=(1.-smoothstep(.14,1.14,edge))*(1.-smoothstep(.45,1.,t+(n-.5)*.27));
	float core=(1.-smoothstep(.1,.64,edge))*(1.-smoothstep(.0,.52,t));
	vec3 heat=mix(vec3(.06,.33,1.),vec3(1.,.39,.035),smoothstep(.04,.35,t+.11*n));
	heat=mix(heat,vec3(1.,.095,.004),smoothstep(.36,.8,t));
	vec3 glow=vec3(.94,.21,.014)*exp(-4.*r-2.*t)*.45;
	ALBEDO=(heat*gas*1.24+vec3(.83,.98,1.)*core*(1.37+1.8*cell)+glow)*(.52+.48*power);
	ALPHA=smoothstep(0.,.16,power)*(1.-smoothstep(.8,1.,t));
}
