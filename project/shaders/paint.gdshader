shader_type spatial;
render_mode specular_schlick_ggx;
// body colour in layers: base coat, fine metal flakes, a second colour that shows at an angle, clear lacquer (or none: satin and matt)
uniform vec4 col : source_color; uniform vec4 flip : source_color=vec4(0.0,0.0,0.0,0.0); uniform float metal=0.45; uniform float rough=0.34; uniform float coat=1.0; uniform float flakes=0.0; uniform float keyed=0.0;
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
varying vec3 op;
void vertex(){ op=VERTEX; }
float h(vec3 p){ p=fract(p*0.3183099+0.1); p*=17.0; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
void fragment(){
	vec3 t=texture(tex,UV).rgb; float own=keyed>0.5 ? 1.0-smoothstep(0.12,0.30,t.r-max(t.g,t.b)) : 0.0; vec3 plain=t; if(keyed>0.5) t=vec3(1.0); float g=dot(t,vec3(.333)); float a=1.0-clamp(dot(NORMAL,VIEW),0.0,1.0); float f=pow(a,3.0);
	vec3 c=mix(col.rgb,col.rgb*0.5,f); c=mix(c,flip.rgb,flip.a*smoothstep(0.15,0.75,a));
	float s=0.0; if(flakes>0.0){ float d=length(VERTEX); float k=h(floor(op*420.0)); s=step(0.93,k)*smoothstep(9.0,2.0,d)*flakes; }
	ALBEDO=(c*0.62+s*0.35*(c+0.15))*mix(0.25,1.0,smoothstep(0.1,0.75,g)); METALLIC=mix(metal,1.0,s); ROUGHNESS=mix(rough,0.18,s); CLEARCOAT=coat; CLEARCOAT_ROUGHNESS=0.03; SPECULAR=mix(0.35,0.6,coat);
	if(own>0.0){ ALBEDO=mix(ALBEDO,plain*0.6,own); METALLIC*=1.0-own; ROUGHNESS=mix(ROUGHNESS,0.55,own); CLEARCOAT*=1.0-own; }
}
