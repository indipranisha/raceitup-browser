shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float travel;
uniform float focus;
uniform float exposure;
uniform bool day;
uniform bool motion;
uniform float clock;

float luma(vec3 c){return dot(c,vec3(.2126,.7152,.0722));}
vec3 bright(vec3 c){
	float red=max(0.,c.r-max(c.b,c.g)-.4);
	return c*smoothstep(.72,1.,luma(c))+vec3(red,red*.06,.0)*.53;
}

void fragment(){
	vec2 p=SCREEN_UV-.5;
	float radius=dot(p,p);
	float edge=smoothstep(.055,.33,radius);
	// Give the edges of the frame a shorter focal plane than the centre.
	float lod=smoothstep(.03,.31,radius)*focus*3.6;
	vec2 d=motion?p*travel*edge*.025:vec2(0.);
	vec3 c=textureLod(frame,SCREEN_UV,lod).rgb*.5;
	c+=.25*(textureLod(frame,SCREEN_UV+d,lod).rgb+textureLod(frame,SCREEN_UV-d,lod).rgb);
	vec3 wide=textureLod(frame,SCREEN_UV,4.).rgb;
	vec3 near=textureLod(frame,SCREEN_UV,2.3).rgb;
	vec3 halation=bright(near)*.33+bright(wide)*.24;
	// Horizontal diffusion around bright sources rather than a fixed flare.
	for(int j=1;j<=4;j++){
		float i=float(j);
		vec2 dx=vec2(i*i*.003,0.);
		float level=1.4+.52*i;
		halation+=(bright(textureLod(frame,SCREEN_UV+dx,level).rgb)+bright(textureLod(frame,SCREEN_UV-dx,level).rgb))*.058;
	}
	float y=luma(c);
	c=mix(vec3(y),c,day?.91:.87);
	c=max(c-(day?.082:.044),vec3(0.))*1.095;
	c*=mix(vec3(.65,.88,1.09),day?vec3(1.06,.96,.87):vec3(.98,1.,1.04),smoothstep(.16,.88,y));
	c+=vec3(.009,.023,.036)+halation*(day?.45:.83)*vec3(.86,.94,1.04);
	// Roll off the shoulder without tinting white highlights.
	vec3 shoulder=max(c-.73,vec3(0.));
	c=min(c,vec3(.73))+.27*(1.-exp(-shoulder*4.6));
	c=c*exposure*(1.-.38*edge);
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy+floor(clock*24.),vec2(.06711,.00584))))-.5;
	COLOR=vec4(c+.012*grain,1.);
}
