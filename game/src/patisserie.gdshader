shader_type spatial;

// Cylindrical UVs define the curtain wall. Offset the interior behind the glass
// with the viewing direction, keeping the golden mullions on the outside.
uniform float daylight=1.;
uniform sampler2D skyline : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec3 view_ray=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz);
	vec2 sphere=vec2(atan(view_ray.x,view_ray.z)/6.283185+.5,acos(clamp(view_ray.y,-1.,1.))/3.14159);
	vec3 reflection=min(vec3(2.3),texture(skyline,sphere).rgb);
	vec2 pane=vec2(UV.x*32.,UV.y);
	float bay=floor(pane.x);
	float lit=smoothstep(.26,.71,fract(bay*.618));
	float depth=dot(VIEW,NORMAL);
	vec2 inside=pane+vec2(dot(cross(NORMAL,vec3(0.,1.,0.)),VIEW),VIEW.y)*.36;
	float drapes=.65+.25*cos(inside.x*35.);
	float sill=step(.025,abs(fract(inside.y)-.68));
	float glow=(.35+.65*drapes)*sill*lit*(.5+.5*sin(inside.y*3.14159));
	float bar=1.-smoothstep(.008,.018,abs(pane.y-.23));
	float fresnel=.21+.69*pow(1.-max(depth,0.),3.);
	ALBEDO=mix(vec3(.013,.031,.043),vec3(.13,.09,.07),bar);
	EMISSION=(1.-bar)*(reflection*vec3(.54,.77,.94)*fresnel*(.065+daylight*.9)
		+glow*vec3(1.,.48,.18)*(.055+.61*(1.-daylight)));
	ROUGHNESS=.19;
	METALLIC=.35;
}
