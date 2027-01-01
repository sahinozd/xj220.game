shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/land.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable; uniform float sea;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float h(vec2 p){ return texture(noise,p*0.021+TIME*vec2(0.006,0.003)).r*0.55+texture(noise,p.yx*0.083-TIME*vec2(0.011,0.008)).r*0.30+texture(noise,p*0.31+TIME*vec2(0.021,-0.017)).r*0.15; }
void fragment(){
	vec2 p=wp.xz; float d=length(VERTEX); float e=0.35+d*0.004; float a=h(p); vec2 g=vec2(h(p+vec2(e,0.0))-a,h(p+vec2(0.0,e))-a)/e; float f=1.0/(1.0+d*0.006);
	vec3 n=normalize(vec3(-g.x*2.6*f,1.0,-g.y*2.6*f)); NORMAL=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
	float dep=clamp((sea-land_y(p))/9.0,0.0,1.0); vec3 c=mix(vec3(0.10,0.17,0.16),vec3(0.018,0.045,0.060),dep);
	// surf rolling onto the beach, white caps further out
	float w=sin(dep*26.0+TIME*0.7+texture(noise,p*0.012).r*9.0); float foam=smoothstep(0.55,0.95,w*0.5+0.5)*smoothstep(0.28,0.02,dep)*smoothstep(0.35,0.6,texture(noise,p*0.19).r+0.12); foam=max(foam,smoothstep(0.72,0.80,a)*0.35);
	ALBEDO=mix(c,vec3(0.78,0.82,0.84),foam); ROUGHNESS=mix(0.10+0.10*(1.0-f),0.8,foam); SPECULAR=0.5;
}
