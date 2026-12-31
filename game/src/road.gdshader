shader_type spatial;
render_mode cull_disabled;
uniform bool grid=false;
uniform vec4 lights_xz[4];
uniform float braking;
uniform sampler2D asphalt : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D wear : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool tour=false;
uniform bool candy=false;
uniform int route=0;
uniform float travel;
uniform vec2 phase;
varying vec2 local;
varying float metres;
void vertex(){
	local=tour?UV:VERTEX.xz;
	float ahead=-(MODEL_MATRIX*vec4(VERTEX,1.)).z;
	metres=tour?UV.y:travel+ahead;
	float bank=.009*(1.-UV2.x);
	if(!tour){
		float bend=sin(phase.x+ahead/58.)*(6.+float(route)*1.7)/(58.*58.)+sin(phase.y+ahead/103.)*9./(103.*103.);
		bank=clamp(bend*3.8,-.009,.009);
	}
	VERTEX.y+=bank*local.x;
	NORMAL.x-=bank;
}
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
	// Reuse the existing asphalt samples, including on the low preset.
	float patch_m=mod(metres,200.);
	vec2 hole=vec2((local.x+4.54)*1.85,(patch_m-62.)*.94);
	float pit=1.-smoothstep(.06,1.,dot(hole,hole)+.12*(grit-.6));
	float bump=1.-smoothstep(.05,.75,abs(patch_m-146.));
	ALBEDO*=1.-.45*pit+.13*bump;
	float shoulder=smoothstep(tour && UV2.x>.5?5.55:7.1,tour && UV2.x>.5?5.85:7.4,x);
	if(!tour && (route==1 || route==2)){
		ALBEDO=mix(ALBEDO,vec3(.19,.29,.075)*grit,shoulder);
	}
	if(!tour && route==4){
		float snow=smoothstep(6.25,7.65,x+.83*(grit-.65)+.2*sin(.8*metres));
		ALBEDO=mix(ALBEDO,vec3(.69,.78,.89)*(.66+.49*stone.g),snow);
		ROUGHNESS=mix(ROUGHNESS,.93,snow);
	}
	if(tour || route==2 || route==3 || route==4){
		float wet=1.-smoothstep(12.,20.,abs(patch_m-104.)+2.*(grit-.6));
		float glint=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),5.);
		ALBEDO=ALBEDO*(1.-.39*wet)+vec3(.055,.081,.115)*wet*glint;
		ROUGHNESS=mix(ROUGHNESS,.18+.09*stone.g,wet);
	}
	if(grid){
		// Damp tarmac catches the grazing light between the aggregate.
		ALBEDO*=.47+.21*stone.r;
		ROUGHNESS=.36+.25*stone.g+.12*stone.b;
		SPECULAR=.33;
		// The four light pools move with the actual bumpers, even on the ring.
		EMISSION=vec3(0.);
		vec2 point=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz;
		for(int i=0;i<4;i++){
			vec2 axis=normalize(lights_xz[i].xy-lights_xz[i].zw);
			vec2 rel=point-lights_xz[i].xy;
			float along=dot(axis,rel);
			float behind=dot(-axis,point-lights_xz[i].zw);
			float across=abs(dot(vec2(-axis.y,axis.x),rel));
			float width=.23+.09*max(0.,along);
			float beam=exp(-pow(abs(across-.65)/width,2.))*smoothstep(-.1,.5,along)*exp(-.49*max(0.,along));
			float stop=exp(-abs(across-.66)*3.7)*smoothstep(-.2,.32,behind)*exp(-.86*max(0.,behind));
			EMISSION+=(vec3(.28,.57,.87)*beam+vec3(1.,.036,.01)*stop*(.36+braking))*(.12+.58*stone.r);
		}
	}
}
