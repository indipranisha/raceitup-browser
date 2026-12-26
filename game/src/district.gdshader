shader_type spatial;
// Local metres keep every window and its lighting fixed when a road section moves.
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D skyline : filter_linear, repeat_enable;
uniform float daylight=1.;
uniform bool curtain=false;
varying vec3 wall;
varying vec3 axis;
void vertex(){
	wall=VERTEX;
	axis=NORMAL;
}
void fragment(){
	vec2 uv=vec2(dot(wall.xz,vec2(axis.z,-axis.x)),wall.y)/vec2(curtain?1.48:2.65,3.1);
	vec2 cell=fract(uv)-.5;
	vec2 a=abs(cell);
	vec2 bounds=curtain?vec2(.479,.459):vec2(.288,.337);
	float d=max(a.x-bounds.x,a.y-bounds.y);
	float glass=1.-smoothstep(-.018,.0,d);
	float seed=fract(sin(dot(floor(uv),vec2(72.12,13.21)))*473.73);
	vec3 n=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz);
	vec2 sphere=vec2(atan(n.x,n.z)/TAU+.5,acos(clamp(n.y,-1.,1.))/PI);
	vec3 sky=min(vec3(2.1),texture(skyline,sphere).rgb);
	float grit=texture(stone,uv*.63).r;
	vec3 finish=COLOR.rgb*(.55+.9*grit);
	float trim=1.-smoothstep(.033,.045,d);
	finish=mix(finish,curtain?vec3(.05,.07,.09):vec3(.78,.69,.55)*(.69+grit*.52),trim);
	float blinds=smoothstep(.12,.14,cell.y+seed*.32);
	float bars=max(1.-smoothstep(.008,.017,a.x),1.-smoothstep(.009,.02,abs(cell.y-.158)));
	float fresnel=.16+.57*pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	vec3 interior=mix(vec3(.01,.036,.058),vec3(.17,.21,.22),blinds*.51);
	float pane=glass*(1.-bars);
	ALBEDO=mix(finish,interior,pane)*(1.-step(.458,a.y)*.23);
	ROUGHNESS=mix(.77,.16,pane);
	METALLIC=.32*pane;
	EMISSION=pane*(sky*vec3(.55,.74,.94)*fresnel*(.033+daylight*.76)
		+vec3(1.,.57,.24)*(1.-daylight)*step(.51,seed)*(.48+.45*seed)*(1.-.56*blinds));
}
