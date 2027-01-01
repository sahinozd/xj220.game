shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// raindrops, snowflakes or dust in a box that goes along with the camera; each keeps its own place in the world
uniform vec3 box=vec3(40.0); uniform vec3 fall=vec3(0.0,-10.0,0.0); uniform vec3 col=vec3(1.0); uniform float opacity=0.5; uniform float size=0.02; uniform float streak=0.05; uniform vec3 travel=vec3(0.0);
varying float a;
void vertex(){
	vec3 c=NODE_POSITION_WORLD; vec3 s=VERTEX; vec3 p=s*box+fall*TIME*(0.85+0.3*fract(s.x*37.0));
	if(streak==0.0) p+=vec3(sin(TIME*0.9+s.y*40.0)*0.7,0.0,cos(TIME*0.7+s.x*30.0)*0.7);
	p=mod(p-c+box*0.5,box)-box*0.5+c; vec3 to=CAMERA_POSITION_WORLD-p; float d=length(to); to/=max(d,0.001);
	vec3 v=fall-travel; vec3 along=streak>0.0?v*streak*0.5:CAMERA_DIRECTION_WORLD.yzx*0.0+INV_VIEW_MATRIX[1].xyz*size; vec3 side=streak>0.0?normalize(cross(v,to)+vec3(0.0001))*size*(1.0+d*0.035):INV_VIEW_MATRIX[0].xyz*size; if(streak==0.0){ side*=1.0+d*0.05; along*=1.0+d*0.05; }
	VERTEX=p+side*(UV.x*2.0-1.0)+along*(UV.y*2.0-1.0)-c; a=smoothstep(0.7,3.0,d)*(1.0-smoothstep(box.x*0.32,box.x*0.5,d));
}
void fragment(){ vec2 q=UV*2.0-1.0; float f=streak>0.0?(1.0-abs(q.x))*(1.0-q.y*q.y):smoothstep(1.0,0.2,length(q)); ALBEDO=col; ALPHA=opacity*a*f; }
