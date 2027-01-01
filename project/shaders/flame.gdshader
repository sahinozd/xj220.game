shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// the jet from an exhaust: blue at the pipe with bright knots, orange and torn further back
uniform float power=0.0; uniform sampler2D noise : repeat_enable, filter_linear;
varying float seed;
void vertex(){
	seed=fract(MODEL_MATRIX[3].x*3.1); float t=UV.y;
	VERTEX.xy*=mix(0.6,1.0,power)*(1.0+t*0.5*sin(TIME*61.0+t*9.0+seed*9.0));
	VERTEX.xy+=t*t*0.05*vec2(sin(TIME*53.0+t*5.0),cos(TIME*47.0+t*6.0));
	VERTEX.z*=power*(0.85+0.25*sin(TIME*83.0+seed*20.0)+0.15*sin(TIME*47.0));
}
void fragment(){
	float t=UV.y; float n=texture(noise,vec2(UV.x*0.6+seed,t*0.7-TIME*3.6)).r; float n2=texture(noise,vec2(UV.x*1.7-seed,t*1.9-TIME*5.1)).r;
	float edge=pow(clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),1.8);
	float a=smoothstep(1.0,0.15,t+(0.5-n)*1.1+(0.5-n2)*0.5)*edge*power;
	float knot=0.6+0.9*pow(max(0.0,sin(t*26.0-0.6)),3.0)*(1.0-t); // the shock pattern of a fierce jet
	vec3 c=mix(vec3(0.20,0.45,1.9)*knot,vec3(1.9,0.75,0.16),smoothstep(0.10,0.42,t)); c=mix(c,vec3(1.3,0.24,0.04),smoothstep(0.45,0.95,t));
	ALBEDO=c*a;
}
