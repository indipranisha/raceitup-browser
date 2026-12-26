shader_type spatial;
uniform sampler2D plaster : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 finish : source_color;
uniform float night=0.;
uniform bool tower=false;
varying vec3 wall;
varying vec3 along;
void vertex(){
	wall=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	along=(MODEL_MATRIX*vec4(NORMAL,0.)).xyz;
}
void fragment(){
	float stride=tower?1.62:2.46;
	vec2 uv=vec2(dot(wall.xz,vec2(along.z,-along.x))/stride,wall.y/3.1);
	vec2 grid=fract(uv)-.5;
	vec2 a=abs(grid);
	float noise=fract(sin(dot(floor(uv),vec2(3.78,39.37)))*523.26);
	vec3 stone=texture(plaster,uv*.64).rgb;
	vec3 base=finish*(.60+.63*stone.r);
	vec2 size=tower?vec2(.47,.456):vec2(.312,.345);
	float d=max(a.x-size.x,a.y-size.y);
	float border=1.-smoothstep(.032,.045,d);
	base=mix(base,vec3(.58,.51,.41)*(.46+stone.g),border);
	float glass=1.-smoothstep(-.026,-.008,d);
	vec3 sky=mix(vec3(.016,.042,.071),vec3(.18,.30,.39),smoothstep(-.2,.6,reflect(-VIEW,NORMAL).y));
	float blinds=smoothstep(.12,.14,grid.y+noise*.29);
	vec3 pane=mix(sky,vec3(.19,.21,.22),blinds*.41);
	float mullion=max(1.-smoothstep(.009,.018,a.x),1.-smoothstep(.008,.019,abs(grid.y-.129)));
	pane=mix(pane,vec3(.35,.31,.23),mullion*.87);
	base=mix(base,pane,glass);
	float sill=step(.453,a.y);
	base*=1.-sill*.32;
	ROUGHNESS=mix(.8,.155,glass);
	METALLIC=glass*.43;
	ALBEDO=base;
	EMISSION=vec3(1.,.54,.18)*step(.48,noise)*night*glass*(1.-mullion)*(.34+noise*.57);
}
