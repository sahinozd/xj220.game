shader_type spatial;
render_mode cull_disabled;
void vertex(){ VERTEX+=NORMAL*clamp(-(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).z*0.00055,0.0,0.09); }
void fragment(){ ALBEDO=vec3(0.035); ROUGHNESS=0.7; }
