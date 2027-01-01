shader_type spatial;
//DEFS
render_mode diffuse_burley;
#include "res://shaders/land.gdshaderinc"
global uniform vec3 eye; global uniform vec3 eye2;
uniform sampler2D g1 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D g2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D g3 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n1 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n3 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rn : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gr : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D fmap : filter_linear; uniform vec3 fbox;
uniform vec3 tone=vec3(1.0); uniform float wet=0.0; uniform float sea=-1000.0; uniform float shade_from=51.0;
varying vec3 wp; varying vec3 wn;
#ifdef TERRAIN
uniform float step_m=5.0; uniform float morph0=440.0; uniform float morph1=580.0;
#endif
void vertex(){
#ifdef TERRAIN
	vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; vec2 g=(p-lbox.xy)/step_m; vec2 odd=mod(floor(g+0.5),2.0);
	float h=land_y(p); float w=smoothstep(morph0,morph1,min(distance(p,eye.xz),distance(p,eye2.xz)));
	if(w>0.0&&odd.x+odd.y>0.5){ vec2 o=(odd.x+odd.y>1.5?vec2(1.0,-1.0):odd)*step_m; h=mix(h,0.5*(land_y(p-o)+land_y(p+o)),w); }
	VERTEX.y=h+VERTEX.y-COLOR.r*0.0; wn=vec3(0.0,1.0,0.0);
	float r=beside(p).y; if(r<21.5) VERTEX.y-=0.9*smoothstep(21.5,19.0,r)+0.02; // the strip beside the road lies on top
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
#else
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=NORMAL;
#endif
}
vec3 tg(sampler2D t,vec2 p,vec2 dx,vec2 dy,float s){ return textureGrad(t,p/s,dx/s,dy/s).rgb; }
void fragment(){
	vec2 p=wp.xz; float dist=length(VERTEX);
#ifdef TERRAIN
	vec3 N=land_n(p); float road=0.0; float gv=0.0;
#else
	float road=COLOR.r; float gv=COLOR.g; vec3 N=normalize(mix(land_n(p),normalize(wn),smoothstep(0.0,0.5,road)));
#endif
	float m1=texture(noise,p*0.0031).r; float m2=texture(noise,p.yx*0.017+0.3).r; float m3=texture(noise,p*0.09).r;
	vec2 dx=dFdx(p); vec2 dy=dFdy(p); const mat2 R=mat2(vec2(0.8,0.6),vec2(-0.6,0.8)); vec2 rp=R*p; vec2 rdx=R*dx; vec2 rdy=R*dy;
	float far=smoothstep(12.0,110.0,dist)*0.75+0.12;
	vec2 sh=shade_at(p); float rough=0.93; float spec=0.25; vec3 c; vec3 nt=vec3(0.5,0.5,1.0); float nd=mix(1.0,0.25,smoothstep(20.0,120.0,dist));
	float up=N.y+(m2-0.5)*0.22;
#ifdef SNOW
	vec3 s1=dist<160.0?mix(tg(g1,p,dx,dy,3.4),tg(g1,rp,rdx,rdy,13.0),far):tg(g1,rp,rdx,rdy,13.0); vec3 s2=tg(g2,rp,rdx,rdy,6.0);
	float drift=smoothstep(0.35,0.7,m1*0.5+m2*0.6); c=mix(s1,s2,drift*0.7); c=mix(vec3(dot(c,vec3(0.333))),c,0.5); c=c*0.55+0.36; c*=mix(0.92,1.03,m2);
	c*=mix(vec3(0.95,0.975,1.02),vec3(1.0),drift);
	if(dist<140.0) nt=mix(tg(n1,p,dx,dy,3.4),vec3(0.5,0.5,1.0),0.35);
	rough=0.62; spec=0.35;
	// ploughed bank beside the road: dirty snow with grit
	float bank=smoothstep(0.15,0.8,gv+(m3-0.5)*0.9); vec3 grit=tg(gr,p,dx,dy,1.4); if(gv>0.01) c=mix(c,mix(vec3(0.58,0.58,0.60),grit*0.55,0.45+0.4*m3),bank*0.75);
	// earth and dead grass under the trees
	c=mix(c,tg(g3,p,dx,dy,2.4)*vec3(0.55,0.5,0.45),smoothstep(0.45,1.0,sh.g+(m3-0.5)*0.7)*0.55);
	float st=smoothstep(0.80,0.64,up);
	vec3 rockt=vec3(0.52,0.54,0.58);
#elif defined(SAND)
	vec3 s1=dist<160.0?mix(tg(g1,p,dx,dy,3.0),tg(g1,rp,rdx,rdy,11.0),far):tg(g1,rp,rdx,rdy,11.0); vec3 s2=dist<160.0?mix(tg(g2,rp,rdx,rdy,3.6),tg(g2,p,dx,dy,14.0),far):tg(g2,p,dx,dy,14.0);
	float k=smoothstep(0.42,0.62,m1*0.55+m2*0.35+m3*0.12); c=mix(s1,s2,k); c*=tone*(0.80+0.34*m1)*(0.88+0.24*m2);
	if(dist<140.0) nt=mix(tg(n1,p,dx,dy,3.0),tg(n3,rp,rdx,rdy,3.6),k);
	// ripples left by the wind on loose sand
	float rip=sin(dot(p,vec2(1.9,3.1))+6.0*m2+4.0*m3); float rf=(1.0-k)*smoothstep(60.0,15.0,dist)*(1.0-gv); nt.xy+=vec2(0.05,0.08)*rip*rf; c*=1.0+0.035*rip*rf;
	float ge=smoothstep(0.25,0.7,gv+(m3-0.5)*0.9)*step(0.01,gv); if(ge>0.01) c=mix(c,tg(gr,p,dx,dy,1.4)*tone*vec3(0.95,0.86,0.72)*(0.7+0.4*m2),ge*0.6);
	float st=smoothstep(0.84,0.68,up); vec3 rockt=ROCK;
	c*=1.0-0.25*sh.g;
#else
	// grass: three photographs mixed at different sizes so nothing repeats; dull greens as in real life
	vec3 a=dist<140.0?mix(tg(g1,p,dx,dy,2.6),tg(g1,rp,rdx,rdy,9.6),far):tg(g1,rp,rdx,rdy,9.6); vec3 av=textureLod(g1,p,11.0).rgb;
	a=av*pow(max(a/av,vec3(0.02)),vec3(1.35)); a*=vec3(0.41,0.56,0.28);
	vec4 fm=texture(fmap,(p-fbox.xy)/fbox.z); float isdry=fm.g*FIELDS; float plough=fm.b*FIELDS; float fr=1.0-road;
	vec3 tn2=mix(vec3(0.82,0.94,0.78),vec3(1.16,1.05,0.82),fm.r*FIELDS+(1.0-FIELDS)*m2);
	vec3 dry=tg(g2,rp,rdx,rdy,dist<120.0?3.1:9.0)*vec3(0.62,0.62,0.42);
	c=a*mix(tn2,vec3(1.0,1.0,0.85),road)*tone;
	// withered and trampled patches break up every lawn
	float w0=smoothstep(0.54,0.80,m2*0.55+m3*0.25+m1*0.3); c=mix(c,dry*tone,clamp(w0*0.5+isdry*0.8*fr,0.0,0.92));
	float rows=0.5+0.5*sin((p.x*0.8+p.y*0.6)*2.1); rows=mix(rows,0.5,smoothstep(60.0,240.0,dist)); vec3 dirt=tg(g3,p,dx,dy,2.4);
	c=mix(c,dirt*vec3(0.62,0.52,0.42)*mix(0.75,1.05,rows),plough*fr); c*=mix(1.0,mix(0.86,1.06,rows),isdry*fr);
	c=mix(c,dirt*vec3(0.60,0.52,0.40),smoothstep(0.60,0.74,m3*0.6+m2*0.45)*0.55*road);
	c*=(0.70+0.55*m1)*(0.80+0.40*m2);
	// rank grass and earth along the edges of fields
	float hedge=(1.0-smoothstep(0.06,0.30,fm.a))*FIELDS*fr; c*=mix(1.0,0.62,hedge);
	if(dist<120.0) nt=tg(n1,p,dx,dy,2.6);
	// forest floor: leaves, needles and shade
	float wood=smoothstep(0.25,0.95,sh.g+(m3-0.5)*0.5); c=mix(c,tg(FLOOR,p,dx,dy,2.4)*vec3(0.42,0.38,0.30)*mix(vec3(1.0),vec3(0.75,1.0,0.6),m2),wood*0.85);
	float ge=smoothstep(0.25,0.6,gv+(m3-0.5)*0.9)*step(0.01,gv); if(ge>0.01){ c=mix(c,tg(gr,p,dx,dy,1.4)*vec3(0.62,0.60,0.56)*(0.65+0.5*m2),ge); if(dist<60.0) nt=mix(nt,tg(n3,p,dx,dy,1.4),ge); }
	float hill=smoothstep(0.0,45.0,wp.y); c*=mix(vec3(1.0),vec3(0.80,0.84,0.76)*(0.75+0.5*m2),hill*0.8); // rough pasture up the slopes
	float st=smoothstep(0.78,0.60,up); vec3 rockt=vec3(1.0,0.98,0.93);
#endif
	// rock on steep slopes, projected from the sides
	if(st>0.01){ vec3 w=abs(N); w.y*=0.5; w/=w.x+w.y+w.z; vec3 r=texture(rk,wp.zy/14.0).rgb*w.x+texture(rk,wp.xz/14.0).rgb*w.y+texture(rk,wp.xy/14.0).rgb*w.z; vec3 r2=texture(rk,wp.zy/61.0).rgb*w.x+texture(rk,wp.xz/61.0).rgb*w.y+texture(rk,wp.xy/61.0).rgb*w.z; r=r*0.5+r2*0.6; r=mix(vec3(dot(r,vec3(0.33))),r,0.35)*rockt; c=mix(c,r*0.75,st); nt=mix(nt,texture(rn,(w.x>w.z?wp.zy:wp.xy)/14.0).rgb,st); rough=mix(rough,0.9,st); }
	// wet shingle at the waterline
	float shore=1.0-smoothstep(sea+0.5,sea+4.0,wp.y+m3*2.0); if(shore>0.0){ c=mix(c,tg(gr,p,dx,dy,1.8)*vec3(0.5,0.47,0.42),shore); rough=mix(rough,0.35,shore); }
	// beyond the reach of the real shadows
	c*=1.0-sh.r*0.62*smoothstep(shade_from,shade_from+30.0,dist)*SUNNY; AO=1.0-0.35*sh.g; AO_LIGHT_AFFECT=0.3;
	c*=1.0-0.28*wet; rough=mix(rough,rough*0.72,wet); spec=mix(spec,0.4,wet);
	ALBEDO=c; ROUGHNESS=rough; SPECULAR=spec;
	vec3 tn=vec3(nt.xy*2.0-1.0,0.0)*nd; vec3 wnn=normalize(N+vec3(tn.x,0.0,-tn.y)*0.8); NORMAL=normalize((VIEW_MATRIX*vec4(wnn,0.0)).xyz);
}
