shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// Analytic hot steel fragments. Project the head and the trailing edge into
// view space to get a short exposure streak even in the rear-view mirror.
uniform float age;
uniform float rear;
uniform bool steady;
uniform float seed;
uniform float slip;
uniform float half_width;
uniform bool impact;
uniform vec3 source;
varying float heat;
varying float variation;
float random(float n){
	return fract(sin(n*127.1+seed*13.7)*43758.5453);
}
void vertex(){
	float i=float(INSTANCE_ID);
	float delay=mod(i,3.)<1. ? 0. : random(i+57.0)*.09;
	float t=steady ? .035+.095*random(i+53.) : max(0.,age-delay);
	variation=random(i+.15);
	float lifetime=.25+variation*.15;
	float speed=steady ? 9. : clamp(slip*.72,9.,32.);
	float side=source.x==0. ? (mod(i,2.)<1. ? 1. : -1.) : sign(source.x);
	vec3 start=source;
	float strength=smoothstep(2.,35.,slip);
	// A bumper hit throws a fan out of both corners, with some fragments
	// deflected up the body. Scrapes retain their narrow trailing stream.
	if(impact){
		start.x=side*half_width*(.67+.4*random(i+7.));
		start.z+=sign(source.z)*.055;
	}
	// A second stream escapes from the seam behind the rear wheel,
	// where adjacent bodywork and the guardrail cannot bury the streaks.
	if(!impact && (mod(i,3.)<1. || (steady && mod(i,2.)<1.))){
		start.z=rear-.08;
		start.y=.33;
		start.x=side*max(.91,abs(source.x));
		speed=min(speed,13.);
	}
	vec3 v=vec3(side*(.55+random(i+17.)*3.8),
		-4.3+random(i+9.)*6.3,speed*(.27+random(i+29.)*.92));
	if(impact){
		v.x*=1.48+strength;
		v.y+=(steady?1.3:1.7+strength*2.2);
		v.z=source.z>0. ? v.z*.53 : v.z*.23;
	}
	vec3 p=start+v*t;
	p.y-=7.5*t*t;
	v.y-=15.*t;
	if(p.y<.028){
		// Continue from the first ground crossing with a damped rebound.
		float vy=v.y+15.*t;
		float down=sqrt(vy*vy+30.*(start.y-.028));
		float bounce=t-(vy+down)/15.;
		float lift=max(0.,.38*down*bounce-7.5*bounce*bounce);
		p.y=.028+lift;
		v.y=lift>0. ? .38*down-15.*bounce : 0.;
		v.xz*=.68;
	}
	heat=steady ? 1.-smoothstep(.2,.415,age) : step(delay,age)*(1.-smoothstep(.10,lifetime,t));
	if(!steady) heat*=mix(.73,1.18,strength)*(impact?1.15:1.);
	vec3 eye=(MODELVIEW_MATRIX*vec4(p,1.)).xyz;
	vec3 dv=mat3(MODELVIEW_MATRIX)*v;
	vec2 projected=dv.xy-eye.xy*dv.z/min(-.001,eye.z);
	float length_px=length(projected);
	vec2 dir=projected/max(length_px,.001);
	vec2 cross_dir=vec2(-dir.y,dir.x);
	float width=(.010+.014*random(i+5.))*max(1.,-eye.z*.19);
	eye.xy+=dir*(UV.x-.5)*(.068+min(.65,length_px*(.016+variation*.014)));
	eye.xy+=cross_dir*(UV.y-.5)*width*3.6;
	VERTEX=eye;
}
void fragment(){
	float edge=abs(UV.y*2.-1.);
	float trail=smoothstep(.0,.75,UV.x)*(1.-smoothstep(.88,1.,UV.x));
	float core=exp(-edge*edge*34.);
	float ember=1.-smoothstep(.0,.23,length(vec2((UV.x-.78)*1.65,edge*.58)));
	trail=max(trail,ember);
	vec3 hot=mix(vec3(1.,.11,.008),vec3(1.,.84,.42),min(1.,heat*core+.27*ember));
	ALBEDO=hot*(1.55+variation);
	ALPHA=heat*trail*(core+.45*ember+.31*exp(-edge*edge*3.6));
}
