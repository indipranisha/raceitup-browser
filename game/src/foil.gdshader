shader_type canvas_item;
render_mode unshaded;
uniform vec4 tint : source_color;
uniform float sheen = -1.0;
uniform bool earned = false;

void fragment() {
	// Clipped corners and a two-tone foil rim, independent of card resolution.
	vec2 edge = min(UV, 1.0-UV);
	float inset = min(min(edge.x,edge.y),min(UV.x+UV.y,2.0-UV.x-UV.y)-0.064);
	float slant = UV.x+0.44*UV.y;
	float light = 1.0-smoothstep(0.0,0.71,length((UV-vec2(.50,.41))*vec2(.87,1.2)));
	vec3 ink = vec3(.045,.059,.090);
	vec3 color = ink + light*mix(vec3(.14),tint.rgb,.72)*.41;
	// Brushed diagonal lines and a faint concentric engraving behind the piece.
	float angle = fract(slant*39.0);
	float radius = length((UV-vec2(.50,.409))*vec2(.85,1.0));
	color += .02*step(.55,angle)*smoothstep(.23,.55,radius);
	color += tint.rgb*.1*(1.0-smoothstep(.001,.004,abs(radius-.278)));
	color += tint.rgb*.06*(1.0-smoothstep(.001,.004,abs(radius-.295)));
	// Small racing stripes align the cards with the Play button.
	float stripe = UV.x + .5*UV.y;
	float band = step(.688,UV.y)*step(UV.y,.71);
	color += tint.rgb * band * (step(abs(stripe-.84),.009)+step(abs(stripe-.861),.006));
	color *= 1.0-.43*smoothstep(.56,.76,UV.y);
	float streak = 1.0-smoothstep(.0,.17,abs(slant-sheen));
	color += streak*vec3(.13,.13,.15);
	vec3 rim = mix(vec3(.28,.34,.43),tint.rgb,earned ? .9 : .32);
	rim *= .87+.45*cos(slant*13.0)+.93*streak;
	color = mix(rim,color,smoothstep(.004,.009,inset));
	COLOR = vec4(color, smoothstep(-.001,.003,inset));
}
