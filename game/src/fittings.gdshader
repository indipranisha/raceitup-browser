shader_type spatial;
render_mode cull_disabled;
void fragment(){
	vec3 pigment=COLOR.rgb;
	if(!OUTPUT_IS_SRGB) pigment=pow((pigment+.055)/1.055,vec3(2.4));
	ALBEDO=pigment;
	METALLIC=UV.y;
	ROUGHNESS=UV.x;
	// Diamond-cut edges and visor catch grazing light even in an unlit tunnel.
	float edge=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),4.);
	EMISSION=pigment*(.025+.127*edge)*UV.y;
}
