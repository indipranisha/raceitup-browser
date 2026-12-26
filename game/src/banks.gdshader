shader_type spatial;
render_mode cull_disabled;
uniform sampler2D earth : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D scree : source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform bool alpine=false;
void fragment(){
	float grain=texture(scree,UV*vec2(3.,2.)).g;
	float rock=smoothstep(.21,.43,COLOR.r+grain*.24);
	vec3 grass=texture(earth,UV).rgb*tint;
	vec3 gravel=texture(scree,UV*vec2(1.6,1.)).rgb*vec3(.42,.39,.35);
	ALBEDO=mix(grass,gravel,rock)*(.65+.53*COLOR.g);
	if((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y<0.) NORMAL=-NORMAL;
	if(alpine) ALBEDO*=vec3(.94,.99,1.1);
	ROUGHNESS=.91;
}
