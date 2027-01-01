shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float gain=1.6; uniform float relief=1.0; uniform float bounce=0.16;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec3 c=texture(tex,UV).rgb; float dist=length(VERTEX); vec3 n=normalize(NORMAL);
	// relief from the photograph: dark joints lie deeper than the stones
	float h=dot(c,vec3(0.33)); vec3 dx=dFdx(VERTEX); vec3 dy=dFdy(VERTEX); vec3 r1=cross(dy,n); vec3 r2=cross(n,dx); float det=dot(dx,r1);
	vec3 g=sign(det)*(dFdx(h)*r1+dFdy(h)*r2)*0.10*relief; float fade=smoothstep(90.0,20.0,dist); n=normalize(mix(n,normalize(abs(det)*n-g),fade));
	vec2 u=abs(wn.y)>0.6?wp.xz:(abs(wn.x)>abs(wn.z)?wp.zy:wp.xy); vec3 d=texture(stone_n,u/1.7).rgb*2.0-1.0; n=normalize(n+(VIEW_MATRIX*vec4(d.x*0.35,d.y*0.35,0.0,0.0)).xyz*fade);
	float m=texture(noise,u*0.11).r; float m2=texture(noise,u*0.9).r;
	c*=gain*(0.78+0.3*m)*(0.88+0.24*m2); c=mix(c,c*vec3(0.80,0.88,0.72),smoothstep(0.55,0.75,m)*0.4); // weather and lichen
	ALBEDO=c; NORMAL=n; ROUGHNESS=0.9; SPECULAR=0.25; EMISSION=c*vec3(1.0,0.95,0.85)*bounce;
}
