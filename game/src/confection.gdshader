shader_type spatial;
render_mode cull_disabled;

// UV.x follows the pulled sugar. UV.y wraps once around the rope.
uniform vec3 flavour : source_color;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec2 uv=UV*vec2(1.,.8);
	float pulp=texture(grain,uv*.7).r;
	float flecks=texture(grain,uv*3.).r;
	float strand=UV.x+UV.y+.032*pulp;
	float aa=min(.15,fwidth(strand)*.5);
	float d=abs(fract(strand)-.5);
	float cream=1.-smoothstep(.167-aa,.188+aa,d);
	float edge=1.-smoothstep(.02-aa,.029+aa,abs(d-.257));
	vec3 sugar=mix(flavour,vec3(1.,.84,.61),cream+.52*edge);
	ALBEDO=sugar*(.68+.32*pulp+.18*flecks);
	float crystal=smoothstep(.72,.86,flecks)*(1.-smoothstep(4.,21.,-VERTEX.z));
	ROUGHNESS=.36+.29*pulp-.26*crystal;
	ALBEDO=mix(ALBEDO,vec3(.92,.83,.74),crystal*.31);
	SPECULAR=.43;
	EMISSION=sugar*.065;
}
