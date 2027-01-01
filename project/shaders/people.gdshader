shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// each person's movements are stored as pictures: one row per moment, one point per corner of the body
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D moves : filter_nearest, repeat_disable; uniform sampler2D turns : filter_nearest, repeat_disable;
uniform float cut = 0.0; uniform int first=0; uniform int wide=1024; uniform int rows=4; uniform float excite=0.0;
varying float tone;
const int F=16; // moments per movement: 0 clapping, 1 cheering, 2 relaxed, 3 waving
ivec2 at(int v,int mv,int f){ return ivec2(v%wide,(mv*F+f)*rows+v/wide); }
void vertex(){
	int v=first+VERTEX_ID; int mv=int(INSTANCE_CUSTOM.g*4.0+0.01); float speed=INSTANCE_CUSTOM.b*0.4+0.8;
	if(mv==2&&excite>0.5) mv=3; if(mv==0&&excite>0.8) mv=1;
	float len=mv==0?1.15:mv==1?1.6:mv==2?5.0:1.9; float t=fract(TIME*speed/len+INSTANCE_CUSTOM.r)*float(F); int f=int(t); int f2=(f+1)%F; float a=fract(t);
	VERTEX=mix(texelFetch(moves,at(v,mv,f),0).xyz,texelFetch(moves,at(v,mv,f2),0).xyz,a);
	NORMAL=normalize(texelFetch(turns,at(v,mv,f),0).xyz*2.0-1.0); tone=0.86+0.24*INSTANCE_CUSTOM.a;
}
void fragment(){
	vec4 t=texture(tex,UV); if(t.a<cut) discard;
	ALBEDO=t.rgb*tone; ROUGHNESS=0.8; SPECULAR=0.3; if(!FRONT_FACING) NORMAL=-NORMAL;
}
