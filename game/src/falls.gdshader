shader_type spatial;
void fragment(){
	float a=UV.x*108.;
	float b=UV.y*19.-TIME*5.;
	float spray=sin(a+sin(b))*cos(0.61*a+0.4*sin(b))+0.36*sin(b+a*0.2);
	ALBEDO=mix(vec3(.12,.44,.52),vec3(.89,.96,1.),smoothstep(-1.,.83,spray));
	ROUGHNESS=.33;
}
