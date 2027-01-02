// a light unit: compartments with a bulb and a reflector behind ribbed plastic or glass. Places are in metres on the car, the same left and right.
uniform vec4 cell[8]; // middle x, y, half width, half height
uniform vec4 tint[8]; // colour; w: 0 = square, 1 = round, 2 = headlamp with a round reflector
uniform int cells=0; uniform vec4 rest : source_color=vec4(0.012,0.012,0.014,1.0); uniform float ribbed=0.0; // what lies between the compartments
uniform float on=0.7; // how brightly it burns
uniform float see=1.0; // less than 1: the lamp behind it shows through
varying vec3 op;
void vertex(){ op=VERTEX; }
float line(float v,float w){ float f=fwidth(v)/w; return sin(v/w*6.2832)*clamp(1.0-f*1.6,0.0,1.0); }
void fragment(){
	vec2 p=vec2(abs(op.x),op.y); float fx=line(p.x,0.0075); float fy=line(p.y,0.0105);
	vec3 c=rest.rgb*(1.0+0.35*ribbed*(fx+fy)); vec3 lit=vec3(0.0); vec2 tilt=vec2(fx,fy)*0.10*ribbed; float m=0.0; float r=0.16; float a=see;
	for(int i=0;i<cells;i++){
		vec2 q=(p-cell[i].xy)/cell[i].zw; float kind=tint[i].w; float d=kind==1.0 ? length(q) : max(abs(q.x),abs(q.y)); if(d>1.0) continue;
		vec2 k=(p-cell[i].xy)/min(cell[i].z,cell[i].w); float wall=smoothstep(1.0,0.90,d); float R=length(k);
		if(kind==2.0){ // glass, a polished bowl, a bulb in the middle
			float bowl=smoothstep(1.02,0.96,R); float ring=0.5+0.5*cos(R*9.0); float core=smoothstep(0.24,0.10,R);
			c=mix(vec3(0.10,0.105,0.11)*(1.0+0.3*fx),vec3(0.52,0.54,0.56)*(0.25+0.85*ring*(1.0-0.35*R)),bowl); c=mix(c,vec3(0.80,0.80,0.74),core*0.55); c*=0.25+0.75*wall; c*=1.0+0.16*fx;
			m=0.55*bowl; r=0.10; tilt=vec2(fx*0.10,0.0)+k*0.18*bowl; lit=vec3(1.0,0.94,0.82)*(0.25*bowl+1.4*core)*on*step(0.0,op.z);
		} else {
			float bulb=exp(-dot(k,k)*1.5); float prism=0.5+0.25*(fx+fy); vec3 t=tint[i].rgb;
			c=t*(0.20+0.30*prism+0.45*bulb)*(0.18+0.82*wall); tilt=vec2(fx,fy)*0.13; r=0.13; m=0.0;
			if(t.g<0.12) lit=t*(0.10+0.95*bulb+0.18*prism)*wall*on*0.55;
		}
		a=max(a,see+0.25*clamp(on*0.2,0.0,1.0));
	}
	ALBEDO=c; METALLIC=m; ROUGHNESS=r; SPECULAR=0.6; CLEARCOAT=1.0; CLEARCOAT_ROUGHNESS=0.03; EMISSION=lit;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(tilt,0.0,0.0)).xyz);
#ifdef CLEAR
	ALPHA=a;
#endif
}
