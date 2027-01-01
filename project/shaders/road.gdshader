shader_type spatial;
uniform sampler2D a1 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D an : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ar : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet=0.0; uniform float cover=0.0; uniform float rain=0.0;
varying vec2 rp; varying vec3 wp;
void vertex(){ rp=UV; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float line(float x,float c,float w){ float aa=fwidth(x)+0.004; return smoothstep(w+aa,w-aa,abs(x-c)); }
void fragment(){
	vec2 p=rp; // metres across (-7..7) and along
	float dist=length(VERTEX); float m1=texture(noise,wp.xz*0.009).r; float m2=texture(noise,wp.zx*0.045+0.3).r; float m3=texture(noise,wp.xz*0.4).r; float ms=texture(noise,vec2(p.x*0.35,p.y*0.012)).r;
	vec3 c=texture(a1,p/2.4).rgb; vec3 cb=texture(a2,vec2(p.y,p.x)/2.9+0.37).rgb; vec3 cf=texture(a2,p/0.83).rgb; c=mix(c,cb*0.42,0.55)*mix(1.0,dot(cf,vec3(0.9)),0.7*smoothstep(45.0,8.0,dist)); float l=dot(c,vec3(0.33)); c=mix(vec3(l),c,0.6);
	// stretches laid at different times
	float bay=floor(p.y/83.0); float lay=fract(sin(bay*12.99+1.0)*437.5); c*=mix(0.82,1.12,lay);
	// polished wheel tracks, oil down the middle of each lane
	float wt=0.0; float oil=0.0; for(int i=-1;i<=1;i++){ float x=p.x-float(i)*4.667; wt=max(wt,exp(-pow((abs(x)-0.82)/0.36,2.0))); oil=max(oil,exp(-pow(x/0.42,2.0))); }
	c*=1.0-0.20*wt*(0.5+ms); c*=1.0-0.16*oil*smoothstep(0.35,0.7,m1);
	c*=(0.72+0.55*m1)*(0.80+0.4*m2);
	// repairs
	float cell=floor(p.y/31.0); float h1=fract(sin(cell*78.23)*4375.5); float h2=fract(sin(cell*39.4)*2375.1); vec2 pc=vec2(mix(-5.0,5.0,h1),cell*31.0+6.0+h2*18.0); vec2 ps=vec2(0.8+h2*1.1,1.2+h1*4.5); vec2 q=abs(p-pc)-ps; float qe=max(q.x,q.y)+(texture(noise,p*0.55).r-0.5)*0.22; float patchy=(h1*h2>0.18)?smoothstep(0.10,-0.10,qe):0.0; float seam=(h1*h2>0.18)?smoothstep(0.05,0.0,abs(qe)):0.0;
	c=mix(c,c*mix(0.80,0.90,m3),patchy); c*=1.0-0.22*seam;
	// tar-sealed cracks
	float cr=abs(texture(noise,p*vec2(0.055,0.031)).r-0.5); float ck=smoothstep(0.006,0.0,cr)*smoothstep(0.50,0.62,m1); ck*=smoothstep(90.0,30.0,dist); c*=1.0-0.16*ck;
	float ro=texture(ar,p/2.4).r; float rough=clamp(ro*0.95+0.12-0.14*wt-0.1*oil-0.08*ck,0.35,1.0);
	// painted lines, worn by traffic
	float dash=smoothstep(0.02,-0.02,abs(mod(p.y,7.5)-3.75)-1.5); float pl=max(line(abs(p.x),6.45,0.09),line(abs(p.x),2.333,0.065)*dash); float wear=smoothstep(0.24,0.55,m3*0.6+m2*0.35+l*0.4); pl*=mix(0.35,0.95,wear);
	c=mix(c,vec3(0.68,0.67,0.63)*(0.75+0.5*l),pl); rough=mix(rough,0.62,pl);
	// dust and grit gather at the edges
	float e=smoothstep(5.9,7.0,abs(p.x)+(m2-0.5)*1.3); c=mix(c,texture(dirt,p/1.4).rgb*0.72,e*0.75*(0.4+m3));
	// snow or sand blown over the road, less where the tyres run
	if(cover>0.0){ float d=smoothstep(4.6,7.0,abs(p.x)+(m2-0.5)*2.6+(m3-0.5)*1.2)*0.95; d=max(d,smoothstep(0.50,0.68,m1*0.5+m2*0.35+ms*0.2-wt*0.16)*0.62*cover); d*=min(1.0,0.55+cover); vec3 sc=texture(dirt,p/2.1).rgb; c=mix(c,cover>0.9?sc*0.6+0.28:sc*0.85,d); rough=mix(rough,0.75,d); }
	// water: a dark film everywhere, puddles in the worn tracks and dips
	float pud=0.0; if(wet>0.0){ pud=smoothstep(0.62-0.22*wet,0.78-0.20*wet,m1*0.35+m2*0.45+wt*0.10+ms*0.15)*step(cover,0.5); float film=wet*(1.0-0.35*pl); c*=1.0-0.42*film; rough=mix(rough,rough*0.42,film); rough=mix(rough,0.045,pud); c*=1.0-0.25*pud; }
	ALBEDO=c; ROUGHNESS=rough; SPECULAR=0.45+0.1*pud; NORMAL_MAP=texture(an,p/2.4).rgb; NORMAL_MAP_DEPTH=0.75*(1.0-0.55*wet)*(1.0-0.96*pud)*mix(1.0,0.3,smoothstep(25.0,120.0,dist));
}
