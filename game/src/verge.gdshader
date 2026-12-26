shader_type spatial;
uniform sampler2D ground : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform bool field=false;
uniform bool snow=false;
varying vec2 local;
void vertex(){
	local=VERTEX.xz;
}
void fragment(){
	vec2 p=local*vec2(.23,.25);
	float cloud=texture(grain,local*.05).g;
	float soil=texture(grain,local*.4).r;
	vec3 surface=texture(ground,p).rgb*tint;
	surface*=.69+.71*cloud+.26*soil;
	if(field){
		float blades=texture(ground,local*.7).r;
		vec3 moss=vec3(.084,.113,.027)*(.42+1.7*blades);
		surface=mix(surface,moss,smoothstep(.18,.73,cloud+.29*soil));
	}
	if(snow) surface*=vec3(.79,.89,1.)*(.87+soil*.27);
	ALBEDO=surface;
	ROUGHNESS=.84;
}
