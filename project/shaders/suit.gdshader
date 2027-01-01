shader_type spatial;
render_mode diffuse_burley;
// a racing suit drawn on a figure in overalls: CUSTOM0 = place on the body at rest, CUSTOM1 = along the arm (0-3), along the leg (0-3), outward
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D chest : source_color, filter_linear_mipmap_anisotropic; // upper half: front, lower half: back
uniform vec3 main_col : source_color; uniform vec3 second : source_color; uniform vec3 trim : source_color;
uniform bool head=false; uniform float level=.20;
varying vec3 p; varying vec3 l; varying float front;
void vertex(){ p=CUSTOM0.xyz; l=CUSTOM1.xyz; front=NORMAL.z; }
float band(float v,float a,float b,float s){ return smoothstep(a-s,a+s,v)*(1.0-smoothstep(b-s,b+s,v)); }
void fragment(){
	vec3 t=texture(tex,UV).rgb; float fold=clamp(max(t.r,max(t.g,t.b))/level,.45,1.5);
	float e=.0025; vec3 c=main_col; float rough=.78; float sheen=.25; vec3 seam=vec3(1.0);
	NORMAL_MAP=texture(nor,UV).rgb; NORMAL_MAP_DEPTH=.9;
	if(head){ // fireproof hood under the helmet
		c=vec3(.80); fold=1.0; NORMAL_MAP_DEPTH=.15; rough=.95;
	}else if(l.x>.0005){
		c=mix(c,second,smoothstep(.10,.13,l.z)*(1.0-smoothstep(.0,.02,l.x-1.86))*step(.0,l.x)); // white over the top of the sleeve
		c=mix(c,trim,band(l.z,.04,.12,.02));
		c=mix(c,trim,band(l.x,1.80,1.90,.01));
		if(l.x>1.88){ c=mix(vec3(.025),second*.9,smoothstep(.35,.45,l.z)*(1.0-smoothstep(2.50,2.54,l.x))); fold=1.0; rough=.85; NORMAL_MAP_DEPTH=.5; } // gloves
	}else if(l.y>.0005){
		c=mix(c,second,smoothstep(.72,.75,l.z));
		c=mix(c,trim,band(l.z,.62,.73,.015));
		if(l.y>1.80){ c=mix(vec3(.022),trim,band(l.y,1.80,1.84,.005)); fold=1.0; rough=.6; if(p.y<.028) c=vec3(.62); if(band(p.y,.045,.062,.003)>.5) c=second; } // boots
	}else{
		float yoke=p.y-1.385-.35*max(0.0,abs(p.x)-.04)*step(0.0,front);
		c=mix(c,second,smoothstep(0.0,e*2.0,yoke)); c=mix(c,trim,band(yoke,-.022,0.0,e));
		float side=abs(p.x)-.150; c=mix(c,second,smoothstep(0.0,e*2.0,side)*(1.0-smoothstep(1.30,1.31,p.y)));
		c=mix(c,trim,band(side,-.016,0.0,e)*(1.0-smoothstep(1.30,1.31,p.y)));
		if(front>.05){ vec2 u=vec2((p.x+.135)/.27,(1.372-p.y)/.27); if(u.x>0.0&&u.x<1.0&&u.y>0.0&&u.y<1.0){ vec4 k=texture(chest,vec2(u.x,u.y*.5)); c=mix(c,k.rgb,k.a); }
			c=mix(c,c*.35,band(p.x,-.004,.004,.0012)); } // zip
		else if(front<-.05){ vec2 u=vec2((.145-p.x)/.29,(1.375-p.y)/.29); if(u.x>0.0&&u.x<1.0&&u.y>0.0&&u.y<1.0){ vec4 k=texture(chest,vec2(u.x,.5+u.y*.5)); c=mix(c,k.rgb,k.a); } }
		float belt=band(p.y,1.005,1.050,.002); c=mix(c,vec3(.03),belt); if(belt>.5&&abs(p.x)<.028&&front>0.0){ c=vec3(.5); rough=.3; }
		if(p.y>1.492){ c=mix(trim,vec3(.80),smoothstep(1.530,1.534,p.y)); }
	}
	float weave=.96+.04*sin(p.y*2600.0)*sin((p.x+p.z)*2600.0);
	ALBEDO=c*mix(1.0,fold,.55)*mix(1.0,weave,clamp(1.0-fwidth(p.y)*900.0,0.0,1.0)); ROUGHNESS=rough; SPECULAR=.35; RIM=sheen; RIM_TINT=.6;
}
