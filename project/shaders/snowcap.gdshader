shader_type spatial;
render_mode diffuse_burley, blend_mix, depth_draw_never;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 wn; varying vec3 wp;
void vertex(){ wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ float n=texture(noise,wp.xz*0.21).r; float a=smoothstep(0.30,0.62,normalize(wn).y+(n-0.5)*0.5); ALBEDO=vec3(0.80,0.84,0.90)*(0.9+0.16*n); ROUGHNESS=0.75; SPECULAR=0.3; ALPHA=a*0.97; }
