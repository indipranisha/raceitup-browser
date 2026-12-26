shader_type spatial;
render_mode unshaded, cull_front;
void vertex(){ VERTEX+=NORMAL*0.015; }
void fragment(){ ALBEDO=vec3(1.0,0.77,0.045); }
