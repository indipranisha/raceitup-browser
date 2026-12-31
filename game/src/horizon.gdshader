shader_type sky;
uniform bool grid=false;
uniform sampler2D panorama : source_color, filter_linear, repeat_enable;
uniform float phase=1.0;
uniform float rotation=0.0;
uniform float studio=0.0;
uniform float exposure=1.0;
void sky(){
	float daylight = smoothstep(0.0,90.0,phase)-smoothstep(300.0,390.0,phase);
	float dusk = sin(daylight*PI);
	vec2 uv=SKY_COORDS;
	uv.x+=rotation;
	vec3 raw = texture(panorama,uv).rgb*exposure;
	vec3 sky = min(raw,vec3(2.8));
	vec3 sunset = mix(vec3(1.0),vec3(1.27,0.51,0.25),dusk*(1.0-smoothstep(0.0,0.6,EYEDIR.y)));
	vec3 night = vec3(0.013,0.031,0.082)+min(sky,vec3(1.0))*vec3(0.03,0.055,0.108);
	COLOR=mix(night,sky*sunset,daylight);
	if(studio<0.5){
		float a=(phase-45.0)*TAU/600.0;
		vec3 sun = normalize(vec3(0.68*cos(a),0.46*sin(a),-1.0));
		vec3 moon = normalize(vec3(-sun.x,-sun.y,-0.8));
		float sunDist=length(EYEDIR-sun);
		float moonDist=length(EYEDIR-moon);
		float above = smoothstep(-0.002,0.028,EYEDIR.y);
		COLOR+=above*vec3(1.0,0.78,0.45)*(1.8*(1.0-smoothstep(0.026,0.029,sunDist))+0.21*exp(-sunDist*11.0));
		COLOR+=above*vec3(0.91,0.96,1.0)*(1.0-smoothstep(0.023,0.025,moonDist)+0.16*exp(-moonDist*16.0));
		vec2 tiles = uv*vec2(390.0,195.0);
		float noise=fract(sin(dot(floor(tiles),vec2(12.9898,78.233)))*43758.5453);
		COLOR+=smoothstep(0.03,0.15,EYEDIR.y)*(1.0-daylight)*step(0.94,noise)*(1.0-smoothstep(0.02,0.19,length(fract(tiles)-0.5)));
	} else if(AT_CUBEMAP_PASS) {
		COLOR+=min(raw,vec3(5.0))*0.4;
	}
	if(grid){
		float horizon=exp(-max(0.,EYEDIR.y)*5.);
		vec3 light_dir=normalize(vec3(-.27,.11,.95));
		float distance_to_light=length(EYEDIR-light_dir);
		float halo=exp(-3.7*distance_to_light);
		vec3 warm=mix(vec3(.035,.135,.245),vec3(.98,.36,.12),horizon);
		vec3 cloud=mix(warm,sky*vec3(1.,.72,.58),.23);
		vec3 disc=vec3(1.,.57,.24)*(halo*.56+2.*(1.-smoothstep(.035,.038,distance_to_light)));
		COLOR=mix(COLOR+vec3(.01,.053,.1)*horizon,cloud+disc,daylight);
	}
}
