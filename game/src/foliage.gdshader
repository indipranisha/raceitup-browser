shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D leaves: source_color, filter_linear_mipmap;
uniform sampler2D mask: filter_linear_mipmap;
uniform bool blossom=false;
uniform bool snowy=false;
void fragment(){
	float opacity=texture(mask,UV).r;
	if (opacity < mix(0.37,0.15,smoothstep(20.0,90.0,-VERTEX.z))) discard;
	vec3 leaf=texture(leaves,UV).rgb;
	ALBEDO=leaf*COLOR.rgb*1.25;
	if (blossom) ALBEDO=mix(vec3(.26,.034,.096),vec3(1.0,.66,.79),smoothstep(.04,.43,leaf.g+COLOR.b*.14));
	if (snowy) ALBEDO=mix(ALBEDO,vec3(0.83,0.91,0.97),smoothstep(0.14,0.44,leaf.g)*COLOR.b);
	float rim=1.-abs(dot(NORMAL,VIEW));
	ALBEDO*=.86+.24*leaf.g+.14*rim*rim;
	ROUGHNESS=.79+.16*leaf.r;
}
