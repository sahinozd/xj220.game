shader_type spatial;
render_mode cull_disabled, diffuse_burley, alpha_to_coverage, shadows_disabled;
// a far tree: photographs of the scanned tree from eight sides, lit by the sun of the moment
global uniform vec3 eye; global uniform vec3 eye2;
uniform sampler2DArray col : source_color, filter_linear_mipmap;
uniform sampler2DArray nrm : filter_linear_mipmap;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float gain=1.5; uniform float d_in=170.0; uniform float band=20.0; uniform float snow=0.0; uniform float wind=0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 bloom : source_color = vec4(1.0,1.0,1.0,0.0);
uniform vec3 sun=vec3(0.4,0.7,0.3); uniform vec2 shape=vec2(0.45,0.95); // half the width and the height of the crown as shares of the picture
varying float sh;
uniform vec2 size=vec2(8.0,8.0); // width, height of the photographed square in metres
varying flat vec3 var_tint; varying flat float fade; varying flat vec3 bx; varying flat vec3 bz; varying flat float fr; varying flat vec2 lay2; varying flat float seed; varying float hgt;
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz; vec3 dv=eye-o; vec3 dv2=eye2-o; float d=min(length(dv),length(dv2)); if(eye!=eye2) dv=CAMERA_POSITION_WORLD-o; fade=clamp((d-d_in)/band+1.0,0.0,1.0);
	float s=length(MODEL_MATRIX[1].xyz); vec3 f=normalize(vec3(dv.x,0.0,dv.z)); vec3 r=vec3(f.z,0.0,-f.x);
	vec3 w=o+r*VERTEX.x*size.x*s+vec3(0.0,1.0,0.0)*(VERTEX.y*size.y*s);
	vec3 lx=normalize(MODEL_MATRIX[0].xyz); vec3 lz=normalize(MODEL_MATRIX[2].xyz);
	float a=atan(dot(f,lx),dot(f,lz)); float k=fract(a/6.2831853+1.0)*8.0; float k0=floor(k); fr=smoothstep(0.32,0.68,k-k0);
	lay2=vec2(mod(k0,8.0),mod(k0+1.0,8.0)); var_tint=INSTANCE_CUSTOM.rgb*2.0*tint.rgb; bx=r; bz=f; seed=fract(o.x*0.137+o.z*0.311); hgt=VERTEX.y;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz; NORMAL=normalize((inverse(MODEL_MATRIX)*vec4(f,0.0)).xyz);
	if(fade<=0.0) VERTEX=vec3(0.0);
}
void fragment(){
	vec4 t=texture(col,vec3(UV,lay2.x)); vec3 n=texture(nrm,vec3(UV,lay2.x)).rgb;
	if(fr>0.004){ if(fr>0.996){ t=texture(col,vec3(UV,lay2.y)); n=texture(nrm,vec3(UV,lay2.y)).rgb; } else { vec4 t2=texture(col,vec3(UV,lay2.y)); t=mix(t,t2,clamp(fr*t2.a/max(0.001,mix(t.a,t2.a,fr)),0.0,1.0)*vec4(1.0,1.0,1.0,0.0)+vec4(0.0,0.0,0.0,fr)); n=mix(n,texture(nrm,vec3(UV,lay2.y)).rgb,fr); } }
	float a=t.a; if(fade<1.0){ float q=textureLod(noise,UV*2.3+seed,0.0).r; a*=smoothstep(-0.06,0.06,fade*1.12-0.06-smoothstep(0.2,0.8,q)); }
	n=n*2.0-1.0; vec3 w=normalize(bx*n.x+vec3(0.0,1.0,0.0)*n.y+bz*n.z);
	NORMAL=normalize((VIEW_MATRIX*vec4(w,0.0)).xyz); vec3 c=t.rgb*var_tint; float lu=dot(t.rgb,vec3(0.3,0.6,0.1));
	c=mix(c,bloom.rgb*(0.45+lu*2.2),bloom.a*smoothstep(0.35,0.6,(t.g-t.b)/max(t.g,0.001))); c*=gain;
	if(snow>0.0){ float sn=textureLod(noise,UV*3.1+seed,1.0).r; c=mix(c*0.70,vec3(0.74,0.79,0.86),snow*0.85*smoothstep(0.46,0.98,w.y*0.55+hgt*0.25+(sn-0.5)*1.1+0.22)); } ALBEDO=c;
	// the crown shades itself: a sunny side and a dark side, dark hollows between the branches. No shadow map, so nothing changes when the real shadows begin
	float ex=(UV.x-0.5)/shape.x; float ey=(hgt/shape.y-0.58)/0.45; vec3 cn=normalize(bx*ex+vec3(0.0,ey,0.0)+bz*sqrt(max(0.05,1.0-ex*ex-ey*ey)));
	float hollow=smoothstep(0.02,0.16,lu); sh=smoothstep(-0.25,0.85,dot(normalize(cn+w*0.55),sun))*mix(0.35,1.0,hollow);
	ROUGHNESS=0.9; SPECULAR=0.0; AO=mix(0.45,1.0,smoothstep(0.0,0.7,hgt)); AO_LIGHT_AFFECT=0.5;
	ALPHA=a; ALPHA_SCISSOR_THRESHOLD=0.18; ALPHA_ANTIALIASING_EDGE=0.38; ALPHA_TEXTURE_COORDINATE=UV*512.0;
}
void light(){
	float nl=dot(NORMAL,LIGHT); float l=LIGHT_IS_DIRECTIONAL?sh*(max(nl,0.0)*0.75+0.25):max(nl*0.7+0.3,0.0)*0.8;
	DIFFUSE_LIGHT+=l*ATTENUATION*LIGHT_COLOR/PI;
}
