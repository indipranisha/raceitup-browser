shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float travel;
void fragment(){
	vec2 p=SCREEN_UV-.5;
	float radius=dot(p,p);
	// Short shutter drag at the edge keeps the cars in the centre sharp.
	vec2 delta=p*travel*smoothstep(.075,.4,radius)*.009;
	vec3 c=texture(frame,SCREEN_UV).rgb*.50;
	c+=.25*(texture(frame,SCREEN_UV+delta).rgb+texture(frame,SCREEN_UV-delta).rgb);
	float y=dot(c,vec3(.2126,.7152,.0722));
	c=mix(vec3(y),c,1.07);
	c=c*(1.09-.18*radius)-.035;
	c+=mix(vec3(.007,.018,.032),vec3(.024,.008,-.012),smoothstep(.19,.88,y));
	c*=1.-.28*smoothstep(.075,.43,radius);
	COLOR=vec4(c,1.);
}
