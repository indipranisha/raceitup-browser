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
	vec3 R=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	float sky=smoothstep(-.18,.55,R.y);
	float card=1.-smoothstep(.012,.086,abs(R.y-.32+.13*R.x));
	// The blue visor has a darker lower half and reflects the sky above it.
	float visor=step(.18,pigment.b-pigment.r)*UV.y;
	ALBEDO*=mix(1.,.42+.58*sky,visor);
	EMISSION=pigment*(.022+.12*edge)*UV.y
		+vec3(.72,.85,1.)*UV.y*(.12*card+.035*sky)*(.32+edge+visor);
}
