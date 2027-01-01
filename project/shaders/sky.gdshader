shader_type sky;
uniform sampler2D pano : filter_linear, source_color, hint_default_black, repeat_enable;
uniform float turn=0.0; uniform float gain=1.0; uniform float sun_clip=6.0; uniform vec3 tint : source_color=vec3(1.0); uniform float haze=0.0; uniform vec3 haze_col : source_color=vec3(0.6);
void sky(){
	float u=atan(EYEDIR.x,-EYEDIR.z)/6.2831853+turn; float v=acos(clamp(EYEDIR.y,-1.0,1.0))/3.14159265;
	vec3 c=textureLod(pano,vec2(fract(u+1.0),clamp(v,0.0,0.497)),0.0).rgb; c=min(c,vec3(AT_CUBEMAP_PASS?sun_clip:40.0))*tint*gain;
	c=mix(c,haze_col,haze*exp(-max(EYEDIR.y,0.0)*(haze>0.8?3.0:7.0))); // mist, dust or falling snow hides the horizon
	if(EYEDIR.y<0.0) c=mix(c,vec3(0.085,0.09,0.075)*gain,smoothstep(0.0,-0.06,EYEDIR.y)*(AT_CUBEMAP_PASS?1.0:0.0));
	COLOR=c;
}
