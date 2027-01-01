shader_type spatial;
render_mode cull_disabled, diffuse_burley, alpha_to_coverage;
// grass that travels with the camera: every clump looks up its own ground height, so all fields are covered, not only the verge
#include "res://shaders/land.gdshaderinc"
global uniform vec3 eye; global uniform vec3 eye2;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D fmap : filter_linear; uniform vec3 fbox;
uniform float reach=28.0; // where the last clump has gone
uniform vec3 tone=vec3(1.0); uniform float thick=1.0; uniform float amp=0.05; uniform float verge=1.0; uniform float fields=1.0; uniform float snow=0.0; uniform float sunny=1.0;
varying flat vec3 tint; varying float hh; varying flat float shd;
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz; float d=min(distance(o.xz,eye.xz),distance(o.xz,eye2.xz)); float r=INSTANCE_CUSTOM.a;
	float out_d=reach*(r<0.3?1.0:r<0.6?0.72:0.46); float s=1.0-smoothstep(out_d*0.62,out_d,d);
	tint=vec3(0.0); hh=0.0; shd=0.0;
	if(s<=0.0){ VERTEX=vec3(0.0); }else{ // clumps that are too far away or do not grow here cost next to nothing
	vec2 b=beside(o.xz); float road=b.y;
	if(road<8.3){ VERTEX=vec3(0.0); }else{
	float y=land_y(o.xz); if(road<26.0) y=mix(b.x,y,smoothstep(23.0,26.0,road));
	vec4 fm=textureLod(fmap,(o.xz-fbox.xy)/fbox.z,0.0); vec2 sh=shade_lod(o.xz); float m1=textureLod(noise,o.xz*0.0031,0.0).r; float m2=textureLod(noise,o.zx*0.017+0.3,0.0).r; float m3=textureLod(noise,o.xz*0.09,0.0).r;
	float open=smoothstep(19.0,24.0,road);
	// how much grows here: gravel edge bare, short beside the road, long further away, thin in the woods and on ploughed land
	float dens=thick*smoothstep(8.2,10.2,road+(m3-0.5)*2.0)*mix(1.0,0.35+0.9*smoothstep(0.3,0.6,m3),0.45); dens*=1.0-0.8*smoothstep(0.3,0.8,sh.g); dens*=1.0-fields*open*step(0.5,fm.b)*0.9;
	float k=fract(r*7.13+o.x*0.37+o.z*0.73); if(k>dens){ VERTEX=vec3(0.0); }else{
	s*=mix(0.60,1.0,smoothstep(8.6,13.0,road))*mix(1.0,1.22,open)*(0.8+0.5*m2)*verge; s*=mix(1.0,1.35,fields*open*step(0.5,fm.g));
	VERTEX*=s; hh=VERTEX.y;
	float g=sin(TIME*1.7+o.x*0.35+o.z*0.21)+0.5*sin(TIME*3.7+o.x*0.9); vec2 w=vec2(g,g*0.6)*amp*VERTEX.y*VERTEX.y*12.0;
	vec3 wp=o+mat3(MODEL_MATRIX)*VERTEX; wp.xz+=min(length(w),0.12)*normalize(w+0.0001); vec2 q=wp.xz-o.xz;
	float ex=land_y(o.xz+vec2(1.5,0.0))-land_y(o.xz-vec2(1.5,0.0)); float ez=land_y(o.xz+vec2(0.0,1.5))-land_y(o.xz-vec2(0.0,1.5)); vec2 sl=vec2(ex,ez)/3.0;
	if(road<26.0){ vec2 bx=beside(o.xz+vec2(0.8,0.0)); vec2 bz=beside(o.xz+vec2(0.0,0.8)); if(bx.y<30.0&&bz.y<30.0) sl=clamp(vec2(bx.x-b.x,bz.x-b.x)/0.8,-0.8,0.8); }
	wp.y=y+(wp.y-o.y)+dot(sl,q)-0.02; VERTEX=(inverse(MODEL_MATRIX)*vec4(wp,1.0)).xyz;
	tint=INSTANCE_CUSTOM.rgb*2.0*(0.70+0.55*m1)*(0.80+0.40*m2)*tone; tint=mix(tint,tint*vec3(1.5,1.2,0.78),clamp(smoothstep(0.54,0.80,m2*0.55+m3*0.25+m1*0.3)*0.6+fields*open*fm.g*0.9,0.0,1.0));
	shd=sh.r*smoothstep(75.0,105.0,d)*sunny;
	NORMAL=normalize(mix(NORMAL,inverse(MODEL_NORMAL_MATRIX)*normalize(vec3(-sl.x,1.0,-sl.y)),0.8));
	}}}
}
void fragment(){
	vec4 t=texture(tex,UV); vec3 c=t.rgb*tint*mix(0.55,1.2,smoothstep(0.0,0.17,hh)); c=mix(c,vec3(0.78,0.82,0.88),snow*smoothstep(0.10,0.0,hh)*0.8);
	ALBEDO=c*(1.0-0.62*shd); ROUGHNESS=0.75; SPECULAR=0.2; BACKLIGHT=c*vec3(0.8,0.85,0.4)*(1.0-shd); if(!FRONT_FACING) NORMAL=-NORMAL;
	ALPHA=t.a; ALPHA_SCISSOR_THRESHOLD=0.18; ALPHA_ANTIALIASING_EDGE=0.32; ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(tex,0));
}
