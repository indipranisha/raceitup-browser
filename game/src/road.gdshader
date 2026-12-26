shader_type spatial;
render_mode cull_disabled;
uniform sampler2D asphalt : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D wear : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool tour=false;
uniform bool candy=false;
uniform int route=0;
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
	if(!candy && !tour){
		// Recessed shoulders, patch joints and weathering vary by surface.
		float salt=texture(wear,local*.5).g;
		float shoulder=smoothstep(7.1,7.7,x+salt*.24);
		float seam=line(x-5.36+salt*.085,.014);
		color*=1.-seam*.32*(1.-stripe);
		vec3 gutter=stone*vec3(.55,.53,.49);
		if(route==0) gutter=stone*vec3(1.07,.95,.74);
		if(route==1) gutter=stone*vec3(.69,.5,.31);
		if(route==4) gutter=mix(gutter,vec3(.71,.78,.88),smoothstep(7.57,8.,x+salt*.38));
		color=mix(color,gutter,shoulder);
		if(route==7){
			// Grid box corners in the direction of travel on each carriageway.
			float along=z*sign(local.x);
			float corner=max(line(rut-1.21,.039)*line(along-3.,.69),line(along-3.69,.039)*step(.71,rut)*step(rut,1.25));
			color=mix(color,vec3(.79)*grit,corner);
			float rib=line(mod(z+.5,1.)-.5,.022);
			vec3 paint=mix(vec3(.89,.037,.012),vec3(.98,.94,.84),step(1.,mod(z+.23*x,2.)));
			color=mix(color,paint*grit*(1.-.45*rib),step(7.39,x));
			color=mix(color,vec3(.012,.44,.83),line(x-7.23,.095));
		}
		color*=1.-.32*smoothstep(7.8,8.14,x);
		// Fine aggregate relief fades before subpixel shimmer at speed.
		float close=1.-smoothstep(3.,24.,-VERTEX.z);
		vec2 aggregate=texture(asphalt,local).rg-.35;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(aggregate.x,0.,aggregate.y)*.09*close);
	}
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
	if(!tour && (route==3 || route==4 || route==7)) ROUGHNESS-=.14+.09*stone.r;
}
