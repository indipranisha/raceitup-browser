shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount;
uniform float turn;
uniform int camera;
uniform bool balanced=false;
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 p=uv-vec2(.5,camera==0?.37:.46);
	float weight=smoothstep(.115,.54,length(p));
	// The road centre and every foreground gauge stay in focus.
	if(camera==0) weight*=smoothstep(.137,.225,abs(p.x));
	if(camera==1) weight*=1.-smoothstep(.43,.515,uv.y)*smoothstep(.0,.13,uv.x)*(1.-smoothstep(.56,.73,uv.x));
	if(camera==2 || camera==1) weight*=1.-smoothstep(.6,.72,uv.y);
	vec2 velocity=(p+vec2(turn*.087,0.))*weight*amount;
	vec3 color=texture(scene,uv).rgb;
	if(weight>.003){
		// Bias samples towards the vanishing point to avoid clamping the outer edge.
		float steps=(amount>.062?16.:8.)*(balanced?.5:1.);
		vec3 sum=vec3(0.);
		float total=0.;
		for(int i=0;i<16;i++){
			if(float(i)>=steps) break;
			float f=(float(i)+.5)/steps;
			float w=1.-.62*f;
			sum+=texture(scene,uv-velocity*f).rgb*w;
			total+=w;
		}
		color=mix(color,sum/total,.88);
	}
	COLOR=vec4(color,1.);
}
