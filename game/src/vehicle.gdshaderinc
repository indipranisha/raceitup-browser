uniform sampler2D brand_logo : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D original : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D details : hint_normal,filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
uniform sampler2D artwork : source_color,filter_linear,repeat_disable;
uniform float protection=0.0;
uniform float shield_fade=0.0;
uniform bool damaged=false;
uniform vec4 dents[4];
varying float panel_damage;
uniform bool separate_wheels=true;
uniform vec3 center;
uniform vec3 extent;
uniform vec3 metres;
uniform vec3 axle;
uniform vec3 doors;
uniform vec4 paint[14];
uniform vec3 tint;
uniform float tint_strength;
uniform float finish;
uniform int model;
uniform int selected;
uniform int signal;
uniform bool stripes;
uniform bool player;
uniform bool lights;
uniform bool showroom;
uniform bool glazed;
uniform bool brake;
uniform bool reverse_lights;
uniform bool bonnet_view;
varying vec3 pos;
varying vec3 direction;
varying vec3 cabin_eye;
void vertex(){
	pos=(VERTEX-center)/extent*vec3(-1.,0.5,-1.)+vec3(0.,0.5,0.);
	panel_damage=0.;
	// Fixed-size panel deformation in car space. No mesh rebuilds or extra passes.
	if(damaged){
		vec3 point=pos*metres;
		for(int i=0;i<4;i++){
			if(dents[i].w<=0.) continue;
			vec3 d=point-dents[i].xyz;
			vec3 outward=i<2?vec3(sign(dents[i].x),0.,0.):vec3(0.,0.,sign(dents[i].z));
			vec3 q=d*vec3(1.24,2.34,1.24);
			float falloff=1.-smoothstep(.0,1.,dot(q,q));
			float depth=dents[i].w*falloff;
			VERTEX+=outward*depth*extent/metres;
			NORMAL=normalize(NORMAL+vec3(1.,-1.,1.)*q*depth*5.);
			panel_damage=max(panel_damage,depth*4.);
		}
	}
	vec3 camera_local=inverse(MODELVIEW_MATRIX)[3].xyz;
	cabin_eye=(camera_local-center)/extent*vec3(-1.,0.5,-1.)+vec3(0.,0.5,0.);
	direction=NORMAL*vec3(-1.,1.,-1.);
}
vec4 stamp(int part,vec2 p){
	p.y=-p.y;
	vec2 tile=vec2(float(part%4),float(part/4));
	return texture(artwork,(tile+clamp(p+0.5,0.004,0.996))*0.25)*step(max(abs(p.x),abs(p.y)),0.499);
}
// Analytic upholstery behind the glass. Intersect in body space so the
// seats have depth in turntable views without alpha sorting the whole shell.
float upholstery(vec3 origin,vec3 ray,vec3 centre,vec3 size){
	vec3 v=(centre-origin)/size;
	vec3 axis=normalize(ray/size);
	float along=max(0.0,dot(v,axis));
	float r=length(v-axis*along);
	return 1.0-smoothstep(0.94,1.04,r);
}
vec3 interior(float belt,out vec3 driver_light){
	driver_light=vec3(0.);
	vec3 ray=normalize(pos-cabin_eye);
	float seats=0.;
	float rests=0.;
	for(int i=0;i<2;i++){
		float side=i==0?-0.435:0.435;
		for(int j=0;j<2;j++){
			float z=j==0?doors.y-0.058:doors.z-0.077;
			seats=max(seats,upholstery(pos,ray,vec3(side,belt-0.065,z),vec3(0.316,0.186,0.075)));
			rests=max(rests,upholstery(pos,ray,vec3(side,belt+0.146,z+0.01),vec3(0.170,0.083,0.052)));
		}
	}
	float sky=smoothstep(belt-0.04,belt+0.27,pos.y+ray.y*0.88);
	vec3 reflected=mix(vec3(0.055,0.069,0.083),vec3(0.42,0.53,0.59),sky);
	vec3 fabric=mix(vec3(0.05,0.047,0.043),vec3(0.155,0.15,0.143),sky);
	vec3 cabin=mix(reflected,fabric,max(seats,rests));
	// Project the helmet and suit behind the windshield with the seat geometry.
	vec3 head=vec3(-.435,belt+.117,doors.y-.153);
	vec3 size=vec3(.163,.108,.079);
	vec3 v=(head-pos)/size;
	vec3 axis=normalize(ray/size);
	float t=dot(v,axis);
	float d=length(v-t*axis);
	float shoulders=upholstery(pos,ray,head-vec3(0.,.15,0.),vec3(.27,.107,.081));
	cabin=mix(cabin,vec3(.094,.115,.154),shoulders);
	if(t>0. && d<1.){
		vec3 n=axis*(t-sqrt(max(0.,1.-d*d)))-v;
		vec3 helmet=mix(vec3(.61,.64,.7),vec3(.95,.18,.045),smoothstep(.26,.34,abs(n.x)));
		if(abs(n.y-.12)<.335 && n.z<.18) helmet=mix(vec3(.012,.024,.046),vec3(.09,.29,.44),smoothstep(.02,.38,n.y));
		if(abs(n.y+.36)<.04) helmet=vec3(.025);
		driver_light=helmet*(.22+.08*n.y)*(1.-tint_strength);
		cabin=helmet*(.64+.34*n.y)+vec3(.11)*pow(max(0.,dot(n,vec3(-.48,.66,-.57))),18.);
	}
	return cabin;
}
void fragment(){
	// Screen-door transparency preserves opaque depth ordering and costs no
	// additional render pass. Leave the wheels and safety lights visible.
	if(shield_fade>0.0){
		vec2 pixel=floor(FRAGCOORD.xy);
		float threshold=fract(52.982 * fract(dot(pixel,vec2(.06711056,.00583715))));
		if(threshold<.52*shield_fade) discard;
	}
	float x=abs(pos.x);
	float z=pos.z;
	float y=pos.y;
	vec3 dir=abs(direction);
	// Disconnected scan remnants above the pickup roof.
	if(model==2 && y>.971) discard;
	if(bonnet_view && (z>doors.x+0.03 || y<(model==6?.14:.39) || x>0.991)) discard;
	// New Blender bodies use a compact surface palette in the first UV.
	bool bespoke=model>=5;
	int surface=int(floor(UV.x*8.0));
	vec3 rgb=texture(original,UV).rgb;
	if(bespoke){
		rgb=vec3(.029,.031,.039);
		if(surface==0) rgb=vec3(.04,.19,.61);
		if(surface==3) rgb=vec3(.55,.58,.62);
		if(surface==4) rgb=vec3(.78,.85,.94);
		if(surface==5) rgb=vec3(.65,.02,.017);
		if(surface==6) rgb=vec3(.98,.59,.054);
		if(surface==7) rgb=vec3(.88,.28,.025);
	}
	vec3 pack=texture(orm,UV).rgb;
	if(bespoke) pack=vec3(1.,surface==1?.49:.21,surface==3?.92:.18);
	float brightness=max(max(rgb.r,rgb.b),rgb.g);
	float blue=(rgb.b-rgb.r)/max(0.04,brightness);
	float colored=smoothstep(0.125,0.36,blue)*smoothstep(0.018,0.084,brightness);
	float tire=length(vec2((z-(z<0.?axle.x:axle.y))*metres.z,y*metres.y-axle.z));
	if(bespoke && model!=6 && x>.53 && tire<axle.z*1.098 && (surface==0 || (model==8 && surface==1 && x>.88))) discard;
	if(!bespoke && separate_wheels && x>0.51 && tire<axle.z*1.025 && (tire<axle.z*0.955 || colored<0.44)) discard;
	bool side=dir.x>dir.z && dir.x>dir.y*0.66;
	bool rear=z>0.0;
	float belt=model==2?0.681:(model==4?0.589:(model==8?.641:.62));
	bool window=y>belt && y<0.947 && x<0.953 && z>doors.x-0.125 && z<doors.z+0.31 && colored<0.31 && brightness<0.49;
	int part=0;
	vec2 point=vec2(2.);
	if(side){
		int hand=pos.x>0.0?1:0;
		bool front=z<doors.y;
		float w=front?doors.y-doors.x:doors.z-doors.y;
		float mid=front?doors.x+0.5*w:doors.y+0.5*w;
		if(z>doors.x && z<doors.z && tire>axle.z*1.11){
			part=(front?1:3)+hand;
			point=vec2(-sign(pos.x)*(z-mid)*metres.z,(y-(model==6?.32:.405))*metres.y)/min(w*metres.z,metres.y*0.385);
		} else if(y<belt+0.055){
			part=(rear?7:5)+hand;
			point=vec2(-sign(pos.x)*(z-(rear?axle.y:axle.x))*metres.z,(y-belt+0.061)*metres.y)/0.238;
		}
	}
	if(dir.y>0.53 && y>0.89){
		part=12;
		point=vec2(pos.x*metres.x,(z-0.075)*metres.z)/1.12;
	} else if(dir.y>0.44 && z<doors.x-0.04 && y>0.36){
		part=11;
		point=vec2(pos.x*metres.x,(z-(doors.x-1.)*0.5)*metres.z)/0.73;
	} else if(abs(z)>0.795 && y<(rear && model==2?0.435:0.362)){
		part=rear?10:9;
		// Keep the centre of the bumper clear for the permanent plate.
		float sticker_y=rear?(model==2?0.391:(model==1?0.327:0.289)):0.251;
		point=vec2(sign(z)*pos.x*metres.x-(rear?0.565:0.0),(y-sticker_y)*metres.y)/(rear?0.194:0.255);
	} else if(z>0.67 && dir.z>dir.x && y<0.71){
		part=13;
		point=vec2((pos.x-0.41)*metres.x,(y-0.412)*metres.y)/0.267;
	}
	vec3 body=paint[part].rgb;
	float coat=colored;
	if(stripes && (part==11 || part==12)){
		body=mix(body,vec3(0.95,0.94,0.905),1.-smoothstep(0.071,0.076,abs(x-0.136)));
	}
	float tone=clamp(0.92+rgb.b*0.16,0.92,1.08);
	vec3 base=mix(rgb*0.79,body*tone*0.65,coat);
	float rough=mix(clamp(pack.g,0.24,0.84),finish,coat);
	float metallic=mix(pack.b*0.78,0.26,coat);
	if(y>belt && y<0.936 && brightness<0.2 && blue<0.6) window=true;
	if(bespoke) window=surface==2;
	else if(model==4 && y>.647 && y<.928){
		if(z>.886 || (z<-.415 && z>-.68 && x<.69)) window=true;
		if(x>.69 && z<.756 && z>-.28 && y<.896 && colored<.24) window=true;
	}
	if(!bespoke && y>belt && y<.903 && z>doors.x && z<doors.z && x>.64 && colored<.12 && dir.x>.62) window=true;
	// Keep mirrors and pillars opaque. Both passes share the very same mask.
	bool pane=window && x<.963 && y>.528 && z>-.67 && z<.94;
#ifdef GLAZING
	if(!pane) discard;
	float opacity=.28+.76*tint_strength;
#else
	if(glazed && pane) discard;
#endif
	vec3 driver_light=vec3(0.);
	if(window){
		vec3 cabin=rgb*0.38;
#ifdef GLAZING
		cabin=vec3(.009,.018,.027);
		if(z>doors.z && dir.z>.54) opacity+=.06*(1.-smoothstep(.0,.07,abs(fract(y*33.)-.5)));
#else
		if(player && x<.945 && z>doors.x-.18 && (z<doors.z+.33 || dir.z>.43)){
			cabin=interior(belt,driver_light);
			if(z>doors.z && dir.z>0.54 && y>belt+0.035 && y<0.91){
				float heat=abs(fract(y*33.)-0.5);
				cabin*=0.78+0.22*smoothstep(0.0,0.065,heat);
			}
		}
		if(model>=7){
			cabin*=.64;
			driver_light*=.37;
		}
#endif
		base=mix(cabin,tint*0.52,tint_strength);
		rough=showroom && model>=7?.205:.16;
		metallic=0.19+0.25*tint_strength;
		if(side && x>0.53){
			float frame=abs(z-doors.y-0.065*(y-belt))*metres.z;
			if(model==4 || model==1 || model==8) frame=min(frame,abs(z-doors.z)*metres.z);
			float trim=1.-smoothstep(0.048,0.056,frame);
			base=mix(base,vec3(0.038,0.046,0.057),trim);
			rough+=0.16*trim;
#ifdef GLAZING
			opacity=max(opacity,trim);
#endif
		}
	}
	// Panel breaks follow the editable door boundaries in metres. Keep
	// sheet metal smooth and leave the small-scale detail to the trim.
	if(model!=6 && side && !window && x>0.71 && y<belt+0.065 && colored>0.42){
		float sill=model==2?0.29:(model==1?0.224:0.175);
		float span=(y-sill)*metres.y;
		float along=(z-doors.y)*metres.z;
		float front_gap=(z-doors.x)*metres.z;
		float rear_gap=(doors.z-z)*metres.z;
		float rise=max(0.,0.27-span);
		float joint=min(front_gap,rear_gap-rise*rise*1.8);
		float seam=min(abs(along),abs(joint));
		if(joint>0.0) seam=min(seam,abs(span));
		if(model<7 && span>-.01 && tire>axle.z*1.05){
			float aa=clamp(fwidth(seam),.002,.015);
			float gap=1.-smoothstep(0.,.006+aa*.38,seam);
			base*=1.-.49*gap;
			rough+=.27*gap;
		}
		// A narrow shoulder reflection and recessed pull above each door.
		float shoulder=(belt-y)*metres.y-.066+z*.015;
		base*=1.+.15*exp(-abs(shoulder)*56.)-.09*exp(-abs(shoulder-.025)*34.);
		float handle=along<0.?along+.14:(model==4?along-.14:rear_gap-.15);
		vec2 pull=vec2(handle,shoulder-.033);
		float inset=length(pull*vec2(.65,1.0));
		base*=.70+.30*smoothstep(.025,.065,inset);
		float bar=length(vec2(max(abs(pull.x)-.063,0.),pull.y));
		if(bar<.017 && model<7){
			base=mix(vec3(.068,.085,.11),vec3(.71,.77,.81),smoothstep(-.008,.007,-pull.y));
			metallic=.76;
			rough=.25;
		}
	}
	float arch=sign(z)*(z-(z<0.?axle.x:axle.y))*metres.z;
	float liner=length(vec2(arch,max(y*metres.y-axle.z,0.)));
	float lip=model==2?1.36:(model==1?1.38:1.094);
	if(!bespoke && x>.48 && (liner<axle.z*lip || y<.105 || (y<.22 && model==2 && x<.83))){
		base=vec3(.015,.018,.024);
		metallic=.07;
		rough=.69;
		coat=0.;
	}
	// A recessed louvred grille instead of the irregular scanned grille.
	if(!bespoke && z<-.86 && x<.56 && !bonnet_view){
		float centre=model==2?.56:(model==1?.507:(model==4?.456:.451));
		float h=(y-centre)*metres.y;
		float half_h=model==2?.17:(model==1?.148:.116);
		vec2 q=vec2(x*metres.x-h*.26,abs(h))-vec2(.406,half_h)+.05;
		float rim=length(max(q,0.))+min(max(q.x,q.y),0.)-.05;
		if(rim<.012){
			float slat=smoothstep(.18,.36,fract((h+half_h)*24.))*(1.-smoothstep(.36,.53,fract((h+half_h)*24.)));
			base=mix(vec3(.013,.018,.023)+slat*vec3(.19,.21,.24),vec3(.51,.56,.61),smoothstep(-.008,.002,rim));
			metallic=.63;
			rough=.28;
			coat=0.;
		}
	}
	// Dark lower intake with inset satin trim.
	if(!bespoke && z<-.91 && model!=2 && x<.68){
		float lip_y=(model==3?.215:.223)+(model==1?.06:0.);
		vec2 q=vec2(x*metres.x,abs(y-lip_y)*metres.y)-vec2(.482,.072)+.043;
		float edge=length(max(q,0.))+min(max(q.x,q.y),0.)-.043;
		if(edge<.009){
			base=mix(vec3(.016,.022,.032),vec3(.21,.24,.28),smoothstep(-.007,.003,edge));
			metallic=.33;
			rough=.36;
			coat=0.;
		}
	}
	bool front_lamp=z< -0.8 && x>0.47 && y>0.33 && y<0.604 && colored<0.27 && brightness>0.26;
	bool rear_lamp=z>0.78 && rgb.r>rgb.g*1.28 && rgb.r>0.19 && y>0.295;
	vec3 emission=vec3(0.);
	// Carry a shaped tail lamp around the rear corners. The marker
	// and brake share the lens, including on the four darker paint options.
	if(!bespoke && z>.846 && dir.z>.39 && !window){
		float h=model==2?.53:(model==3?.562:(model==1?.538:.548));
		float dy=(y-h)*metres.y;
		float dx=x*metres.x;
		float inner=model==2?.72:.49;
		float depth=model==2?.134:.06;
		float edge=max(abs(dy-.044*dx)-depth,(inner-dx)-dy*.45);
		if(edge<.012 && x<.965){
			rear_lamp=edge<0.;
			base=vec3(.04,.032,.044);
			coat=0.;
		}
		if(abs(dy-.016)<.012 && .16<dx && dx<inner && model!=2){
			base=vec3(.35,.40,.45);
			metallic=.72;
			rough=.24;
		}
	}
	if(bespoke){
		front_lamp=surface==4;
		rear_lamp=surface==5;
		if(model==6 && lights && z<-.80 && y<.23 && x>.7) front_lamp=true;
	}
	// Projector reflectors and light guides over the original low-resolution lamp scans.
	if(!bespoke && z<-.717 && x>.39 && y>.317 && y<.67){
		float dx=x*metres.x;
		float mid=model==2?.546:(model==1?.539:(model==4?.47:.478));
		float dy=(y-mid)*metres.y-.114*(dx-.61);
		float depth=model==2?.133:(model==4?.089:.071);
		float reach=model==0?.15:(model==4?.167:.198);
		vec2 q=vec2(abs(dx-.467-reach-dy*.38)-reach,abs(dy)-depth)+.047;
		float border=length(max(q,0.))+min(max(q.x,q.y),0.)-.047;
		if(border<.01){
			float lamp=length(vec2(min(abs(dx-.553),abs(dx-.665)),dy));
			float rib=.5+.5*sin(265.*dx+3.*sin(61.*dy));
			float reflector=1.-smoothstep(.038,.049,lamp);
			float ring=1.-smoothstep(.002,.008,abs(lamp-.044));
			float lightpipe=1.-smoothstep(.006,.012,abs(border+.017));
			float led=max(lightpipe,.67*ring);
			base=mix(vec3(.081,.099,.13)+.131*rib,vec3(.188,.255,.339),reflector);
			base+=vec3(.51)*exp(-4200.*(lamp-.026)*(lamp-.026))*(.5+.5*clamp(dy/.027,-1.,1.));
			base+=vec3(.49,.56,.61)*led+vec3(.31)*smoothstep(-.01,.004,border);
			metallic=.55;
			rough=.17;
			coat=0.;
			front_lamp=false;
			emission=vec3(.83,.921,1.)*(lights?(reflector*1.58+led):led*.16);
		}
	}
	if(rear_lamp){
		base=vec3(.36,.008,.005)+vec3(.22,.02,.008)*smoothstep(.43,.68,fract(y*66.));
		metallic=.32;
		rough=.22;
	}
	if(rear_lamp) emission=vec3(1.0,0.025,0.007)*(brake?1.65:(lights?0.56:0.07));
	if(front_lamp && lights) emission=vec3(0.84,0.91,1.0)*1.5;
	if(abs(z)>0.85 && y>0.41 && y<0.53 && signal!=0 && pos.x*float(signal)>0.75) emission=vec3(1.,0.46,0.026)*1.86;
	if(z>0.93 && reverse_lights && y>0.37 && y<0.415 && x>0.52 && x<0.68) emission=vec3(1.4);
	if(player){
		if(part>0 && !window && !front_lamp && !rear_lamp && colored>0.45){
			vec4 ink=stamp(part,point);
			base=mix(base,ink.rgb,ink.a);
		}
		// The player's optional team crest and name share the rear side glass.
		if(side && z>doors.y && z<doors.z && y>belt && y<0.90){
			vec2 offset=vec2(-sign(pos.x)*(z-(doors.y+doors.z)*0.5)*metres.z,(y-belt)*metres.y);
			vec4 crest=stamp(0,(offset-vec2(0.,0.302))/0.19);
			vec4 team=stamp(14,(offset-vec2(0.,0.164))/0.62);
			base=mix(mix(base,crest.rgb,crest.a),team.rgb,team.a);
#ifdef GLAZING
			opacity=max(opacity,max(crest.a,team.a));
#endif
		}
		if(z<0.0 && y>0.685 && y<0.964 && dir.z>0.28){
			vec4 name=stamp(15,vec2(-pos.x*metres.x,(y-0.864)*metres.y*0.95)/1.04);
			base=mix(base,name.rgb,name.a);
#ifdef GLAZING
			opacity=max(opacity,name.a);
#endif
		}
		if(part==selected && colored>0.42) emission+=vec3(0.17,0.105,0.006);
	}
	// Apply the maker's badge last on both the full and traffic materials.
	// Preserve the uploaded 76:88 aspect and read left-to-right on either end.
	if(abs(z)>0.80 && x<0.15 && !bonnet_view && (model<7 || abs(z)*metres.z>(model==8?2.204:2.267))){
		float grille=model==2?0.56:(model==1?0.507:(model==4?0.456:0.451));
		float h=rear?(model==2?0.546:0.494):grille;
		if(bespoke) h=rear?(model==6?.778:(model==8?.486:.51)):(model==6?.263:(model==5?.37:.36));
		vec2 q=vec2(pos.x*sign(z)*metres.x,-(y-h)*metres.y);
		vec2 edges=abs(q)-vec2(0.069,0.081);
		float dist=length(max(edges,0.0))+min(max(edges.x,edges.y),0.0)-0.014;
		if(dist<0.004){
			vec3 emblem=texture(brand_logo,q/vec2(0.166,0.192)+0.5).rgb;
			base=mix(emblem,vec3(0.54,0.59,0.66),smoothstep(-0.002,0.002,dist));
			emission=emblem*0.48;
			rough=0.31;
			metallic=0.15;
			coat=0.0;
		}
	}
	if(model>=7){
		vec2 m=vec2(pos.x*metres.x,y*metres.y);
		// Cowl, bonnet perimeter and tailgate shut lines on the curved skin.
		if(coat>.5 && dir.y>.57 && z<-.43 && y<.685){
			float cut=abs(abs(m.x)-(.578+.098*(z+.94)));
			float edge_aa=clamp(fwidth(cut),.002,.012);
			base*=1.-.58*(1.-smoothstep(.001,.003+edge_aa,cut));
		}
		if(model!=8 && coat>.5 && z>.899 && dir.z>.57){
			float u=abs(m.x);
			float cut=min(abs(m.y-(model==8?.395:.565))+max(u-.454,0.),
				abs(u-(.446+.17*(m.y-.57)))+max(.57-m.y,0.));
			base*=1.-.52*(1.-smoothstep(.001,.004+min(.014,fwidth(cut)),cut));
		}
		// The lower door swage rolls the studio highlight towards the sill.
		if(side && coat>.5 && abs(z)<.398 && y<.55){
			float crease=m.y-(model==8?.388:.306)-.042*z;
			base*=1.+.18*exp(-abs(crease)*89.)-.126*exp(-abs(crease-.028)*26.);
		}
		if(surface==1 && z<-.9 && abs(m.x)<.475){
			// Fine perforations recede smoothly as the car gets smaller.
			vec2 pattern=m*vec2(51.,64.);
			float mesh=length(fract(pattern)-.5);
			base*=.32+.43*smoothstep(.24,.45,mesh);
			rough=.35;
			metallic=.43;
		}
		if(surface==3){
			metallic=.82;
			rough=.196;
		}
		if(surface==4 && !lights) emission+=vec3(.23,.27,.30);
		if(model==8){
			// Reflector bowls in body coordinates. The cover stays visible in daylight.
			float u=abs(m.x);
			if(surface==6){
				vec2 centre=m.y<.44?vec2(.687,.379):(m.y<.615?vec2(.591,.562):
					(u>.638?vec2(.696,.66):vec2(.578,.669)));
				vec2 local=(vec2(u,m.y)-centre)/(m.y<.44?vec2(.074,.032):vec2(.043,.037));
				float radius=length(local);
				float ring=1.-smoothstep(.05,.23,abs(radius-.69));
				float spot=exp(-dot(local-vec2(.19,.36),local-vec2(.19,.36))*20.);
				float iris=1.-smoothstep(.36,.55,radius);
				float ridges=.5+.5*cos(38.*local.x+3.*local.y);
				base=vec3(.024,.049,.079)+vec3(.32,.39,.45)*(ring*.55+.20*ridges+.40*spot);
				metallic=.73;
				rough=.105;
				emission=vec3(.78,.9,1.)*(.42*spot+.06*iris+(lights?.52+1.64*iris+.32*ring:0.));
			}
			if(surface==4 && z<-.8){
				rough=.155;
				base=vec3(.51,.62,.68);
				emission=vec3(.78,.91,1.)*(lights?1.35:.39);
			}
			if(rear_lamp){
				// Separate smoked lenses from their narrow light guides.
				float height=m.y;
				float outer=1.-smoothstep(.008,.024,abs(height-(.91-.21*max(u-.73,0.))));
				float lower=1.-smoothstep(.009,.029,abs(length((vec2(u,height)-vec2(.685,.813))*vec2(.94,1.))-.129));
				float bar=1.-smoothstep(.005,.012,abs(height-.83));
				float guide=height>1.3||height<.5?1.:(u<.443?bar:max(outer,lower));
				float facets=.5+.5*cos(340.*height+1.8*cos(122.*u));
				base=vec3(.109,.003,.006)+vec3(.38,.01,.008)*(.18*facets+.45*guide);
				rough=.157;
				metallic=.35;
				float power=brake?1.75:(lights?.73:.135);
				if(height>1.3 && !brake) power=.02;
				emission=vec3(1.,.013,.006)*power*(.13+guide*.96);
			}
			if(surface==1 && z>.84 && y<.27){
				rough=.32;
				base*=.54;
			}
		}
	}
	// Body-space highlights move with the camera. Avoid screen reads and
	// reflection probes on traffic. Scuff marks stay on the struck panel.
	if(player){
		vec3 reflection=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
		float grazing=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),3.);
		// The dark lower sweep and broad ceiling diffusers read as reflections
		// even on the compatibility renderer, without a cubemap or screen copy.
		if(showroom){
			float panel=abs(reflection.y-.50+.18*reflection.z-.08*reflection.x);
			float rim=abs(reflection.y-.82+.11*reflection.x);
			float edge_width=max(.006,min(.065,fwidth(panel)));
			float softbox=.225*exp(-panel*panel*41.)+.14*exp(-rim*rim*76.);
			float strip=.29*(1.-smoothstep(.013,.026+edge_width,panel))+.23*(1.-smoothstep(.005,.019+edge_width,rim));
			float polish=window?.88:mix(.07*metallic,1.-finish,coat);
			if(bespoke && surface==3) polish=.94;
			// Door-length studio cards reflected across the curved coachwork.
			float horizon=smoothstep(-.28,.1,reflection.y);
			float band=reflection.y+.13*reflection.x-.04*reflection.z;
			float wall=smoothstep(-.14,.025,band)*(1.-smoothstep(.04,.23,band));
			float upright=abs(reflection.x+.47*reflection.z);
			float column=1.-smoothstep(.027,.12,abs(upright-.65));
			float fresnel=.16+.84*grazing;
			emission+=polish*fresnel*(vec3(.19,.24,.32)*wall+vec3(.22,.23,.24)*column*horizon);
			base*=1.-.23*coat*(1.-smoothstep(.0,.26,abs(band+.23)));
			base*=mix(1.,.67+.33*horizon,coat);
			emission+=vec3(.81,.91,1.)*(softbox+strip)*(.41+grazing)*polish;
			emission+=vec3(.21,.235,.26)*polish*grazing*(.37+.63*horizon);
		}
		if(window){
			float skyband=smoothstep(-.08,.35,reflection.y);
			emission+=mix(vec3(.005,.008,.014),vec3(.105,.149,.19),skyband)*(.19+.68*grazing);
			rough=mix(rough,.104,.57);
		}else if(coat>.35){
			// Rolled lips, lower body occlusion and a pressed shoulder.
			if(model!=6 && side){
				float arch=abs(tire-axle.z*1.116);
				float crease=abs(y-belt+.083-.017*z);
				base*=.74+.26*smoothstep(.105,.35,y);
				base*=1.-.24*(1.-smoothstep(.005,.026,arch));
				emission+=vec3(.09,.101,.12)*(1.-finish)*(1.-smoothstep(.0,.009,crease))*(.36+grazing);
			}
			float line=abs(reflection.y-.22+.07*reflection.x);
			emission+=vec3(.099,.117,.14)*(.22+grazing)*(1.-smoothstep(.008,.081,line))*(1.-finish);
			if(panel_damage>.001){
				// Fractured clearcoat and exposed primer, in panel space so
				// the marks stay attached to the body as the wheels travel.
				float along=side?z*metres.z:pos.x*metres.x;
				float grain=y*metres.y*361.+3.*sin(6.*along)+sin(39.*along);
				float aa=clamp(fwidth(grain)*.17,0.,.65);
				float cuts=smoothstep(.7-aa,1.+aa,sin(grain)+.26*sin(88.*along));
				base*=1.-.27*smoothstep(.001,.11,panel_damage);
				metallic=mix(metallic,.68,cuts*smoothstep(.03,.2,panel_damage));
				float nick=cuts*smoothstep(.01,.18,panel_damage);
				base=mix(base,vec3(.34,.32,.3),nick*.82);
				rough+=nick*.31;
			}
		}
	}
#ifdef GLAZING
	ALPHA=min(1.,opacity+.27*pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),3.));
#endif
	ALBEDO=base*(1.-panel_damage);
	NORMAL_MAP=texture(details,UV).rgb;
	NORMAL_MAP_DEPTH=bespoke||window?0.0:0.24*(1.0-coat);
	ROUGHNESS=min(1.,rough+panel_damage*.7);
	METALLIC=metallic;
	CLEARCOAT=window?0.5:coat*(0.69-finish);
	CLEARCOAT_ROUGHNESS=0.15;
	AO=mix(pack.r,smoothstep(0.0,0.82,pack.r),coat);
	// A warm pearlescent glint leaves the road and the windshield clear.
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	EMISSION=emission+driver_light+vec3(.105,.076,.027)*protection*coat*(.28+.72*edge)
		+vec3(.9,.52,.095)*shield_fade*(.29+.58*edge);
}
