shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, alpha_to_coverage;
// scanned trees and shrubs. COLOR.r = depth inside the crown, COLOR.g = a random number per leaf cluster
global uniform vec3 eye; global uniform vec3 eye2;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 bloom : source_color = vec4(1.0,1.0,1.0,0.0);
uniform float d_in = -1.0; // complete from this distance
uniform float d_out = 1e6; // starts to thin out at this distance
uniform float band = 10.0;
uniform float cut = 0.4;
uniform float wind = 0.05;
uniform float height = 6.0;
uniform float snow = 0.0;
uniform float gain = 1.0;
uniform float leafy = 1.0; // 0 for bark
varying vec3 var_tint; varying float upw;
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz; float d=min(distance(o,eye),distance(o,eye2));
	float f=min(d_in<0.0?1.0:clamp((d-d_in)/band+1.0,0.0,1.0),clamp((d_out-d)/band+1.0,0.0,1.0)); // the next version is complete before this one leaves
	float h=clamp(VERTEX.y/height,0.0,1.0); float ph=o.x*0.13+o.z*0.17;
	VERTEX.x+=wind*h*h*(sin(TIME*1.3+ph)+0.4*sin(TIME*3.1+ph*2.0+VERTEX.x*2.0));
	VERTEX.z+=wind*h*h*0.7*sin(TIME*1.1+ph*1.7+VERTEX.y);
	VERTEX+=NORMAL*wind*0.15*leafy*sin(TIME*5.0+VERTEX.x*9.0+VERTEX.y*7.0+ph);
	var_tint=INSTANCE_CUSTOM.rgb*2.0; upw=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz).y;
	// whole clusters come and go one by one, never a pattern of dots
	if(f<=mix(0.02,COLOR.g*0.96+0.02,leafy)) VERTEX=vec3(0.0,height*0.5,0.0);
}
void fragment(){
	vec4 t=texture(tex,UV);
	vec3 c=t.rgb*tint.rgb*var_tint*gain; float l=dot(c,vec3(0.3,0.6,0.1));
	c=mix(c,bloom.rgb*(0.45+l*2.2),bloom.a*smoothstep(0.05,0.45,COLOR.r));
	float sn=textureLod(noise,UV*1.7+vec2(upw),1.0).r; float s=snow*smoothstep(0.50,0.94,abs(upw)*0.55*leafy+upw*(1.0-leafy)+0.42*COLOR.r+(sn-0.5)*0.9)*0.92; c=mix(c*mix(1.0,0.62,snow*leafy),vec3(0.74,0.79,0.86),s);
	ALBEDO=c; AO=COLOR.r; AO_LIGHT_AFFECT=0.55; ROUGHNESS=0.72; SPECULAR=0.25;
	NORMAL=FRONT_FACING?NORMAL:-NORMAL; // leaves catch the light the same way on both sides
	BACKLIGHT=c*vec3(0.75,0.8,0.35)*COLOR.r*leafy;
	ALPHA=mix(1.0,t.a,leafy); ALPHA_SCISSOR_THRESHOLD=cut*0.7; ALPHA_ANTIALIASING_EDGE=cut*1.2; ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(tex,0));
}
