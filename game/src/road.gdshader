shader_type spatial;
render_mode cull_disabled;
uniform sampler2D asphalt : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D wear : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool tour=false;
uniform bool candy=false;
varying vec2 local;
void vertex(){local=tour?UV:VERTEX.xz;}
float line(float x,float width){
	float soft=min(0.12,fwidth(x)*0.6);
	return 1.0-smoothstep(width-soft,width+soft,abs(x));
}
void fragment(){
	float x=abs(local.x);
	float z=local.y;
	vec3 road=texture(asphalt,local/4.0).rgb*0.59;
	vec3 stone=texture(wear,local/5.0).rgb;
	road=mix(road,stone*0.49,0.36);
	road*=0.81+texture(asphalt,local/10.0).r*0.64;
	float rut=abs(mod(x,3.5)-1.75);
	road*=0.86+0.14*smoothstep(0.0,0.42,abs(rut-0.8));
	float stripe = max(line(x-7.02,0.084),line(x-3.5,0.076)*line(mod(z+2.5,5.0)-2.5,1.38));
	float grit = 0.33+0.81*texture(asphalt,local/1.0).g;
	vec3 color=mix(road,vec3(0.93)*grit,stripe);
	color=mix(color,vec3(1.0,0.69,0.12)*grit,line(x-0.145,0.059));
	float edge = step(7.53,x);
	color=mix(color,mix(vec3(0.46,0.12,0.073),vec3(0.67),step(2.0,mod(z,4.0)))*grit,edge);
	if(candy){
		// Pigmented asphalt and worn paint share the same aggregate and wheel tracks.
		float shoulder=smoothstep(5.8,7.5,x);
		vec3 paving=road*mix(vec3(1.06,.94,1.24),vec3(1.38,.86,1.52),shoulder);
		float centre=line(x-.145,.065);
		float paint=max(stripe,centre);
		color=mix(paving,mix(vec3(.99,.97,.91),vec3(1.,.62,.055),centre)*grit,paint);
		float diagonal=mod(z+x*.48,2.);
		float rib=1.-line(mod(diagonal+.5,1.)-.5,.018);
		vec3 curb=mix(vec3(.79,.025,.105),vec3(.99,.91,.8),step(1.,diagonal));
		color=mix(color,curb*grit*(.54+.46*rib),edge);
		stripe=max(paint,edge);
	}
	ALBEDO=color;
	ROUGHNESS=0.84-stripe*0.21;
}
