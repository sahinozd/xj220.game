class_name Airship extends Node3D
# the airship of the track editor: it hangs over the circuit near the start and shows a scrolling message on both sides
var home:=Vector3.ZERO
var t:=0.0
var screens:=[]
var props:=[]
const LONG=34.0
static func radius(q:float)->float: return 6.4*pow(maxf(0.0,sin(PI*pow(clampf(q,0,1),.82))),.62) # q from nose to tail
func setup(world,text:String):
	var T=world.T
	var f=T.frame(120.0)
	home=Vector3(f.p.x,maxf(f.p.y,T.land(f.p.x,f.p.z))+46.0,f.p.z)-f.r*float(T.d.standSide)*58.0
	rotation.y=atan2(-f.r.x*float(T.d.standSide),-f.r.z*float(T.d.standSide))+PI*.5
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var c=PackedColorArray()
	var id=PackedInt32Array()
	const A=40
	const R=32
	for i in A+1:
		var q=float(i)/A
		for j in R+1:
			var a=TAU*j/R
			var rib=1.0-.012*absf(sin(a*8.0)) # the seams between the panels of cloth
			v.append(Vector3((q-.5)*LONG,cos(a)*radius(q)*rib,sin(a)*radius(q)*rib))
			var d=(radius(q+.01)-radius(q-.01))/(.02*LONG)
			n.append(Vector3(-d,cos(a),sin(a)).normalized())
			c.append(Color("#b3121f") if q<.10 or q>.90 else (Color("#1b2f57") if absf(cos(a)+.72)<.09 else Color("#e9ebee")))
			if i<A and j<R:
				var o=i*(R+1)+j
				id.append_array([o,o+1,o+R+1,o+1,o+R+2,o+R+1])
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.45
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var hull=MeshInstance3D.new()
	hull.mesh=ArrayMesh.new()
	hull.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,world.arrs(v,n,null,c,id))
	hull.material_override=m
	add_child(hull)
	var red=world.plain(Color("#b3121f"),0.0,.5)
	var dark=world.plain(Color(.10,.11,.13),.4,.4)
	var glass=world.plain(Color(.03,.05,.07),.2,.08)
	for q in 4: # tail fins
		var h=Node3D.new()
		h.rotation.x=PI*.25+q*PI*.5
		add_child(h)
		var p=PrismMesh.new()
		p.size=Vector3(7.0,4.6,.32)
		p.left_to_right=.92
		var fin=MeshInstance3D.new()
		fin.mesh=p
		fin.material_override=red
		fin.position=Vector3(LONG*.40,5.0,0)
		h.add_child(fin)
	world.bx(self,Vector3(7.0,1.9,2.3),Vector3(-2.5,-6.9,0),world.plain(Color("#dfe2e6"),.1,.4))
	world.bx(self,Vector3(6.4,.8,2.36),Vector3(-2.6,-6.6,0),glass)
	for s in [-1.0,1.0]:
		world.beam(self,Vector3(1.6,-6.5,s*1.1),Vector3(2.0,-6.7,s*3.0),.22,dark)
		var pod=MeshInstance3D.new()
		var cm=CapsuleMesh.new()
		cm.radius=.5
		cm.height=2.2
		pod.mesh=cm
		pod.rotation.z=PI*.5
		pod.position=Vector3(2.0,-6.7,s*3.0)
		pod.material_override=dark
		add_child(pod)
		var pr=Node3D.new()
		pr.position=Vector3(3.2,-6.7,s*3.0)
		add_child(pr)
		for b in 3: world.bx(pr,Vector3(.06,2.0,.22),Vector3.ZERO,dark,Vector3(b*TAU/6,0,0))
		props.append(pr)
	# light panels with the message; the picture is as wide as the words
	var line="     "+text.to_upper()+"     ·"
	var wide=clampi(line.length()*78,1024,8192)
	var tex=world.panel_tex(line,"#05070b","#ffc531",wide,128,92)
	var sh=Shader.new()
	sh.code="""shader_type spatial;
render_mode unshaded,cull_back;
uniform sampler2D tex:source_color,filter_linear_mipmap,repeat_enable;
uniform float part; uniform float far=0.0; uniform float gain=1.3;
uniform float shift;
void fragment(){
	vec2 uv=vec2(fract(UV.x*part+shift),UV.y);
	vec3 c=texture(tex,uv).rgb;
	vec2 g=abs(fract(UV*vec2(190.0,34.0))-0.5);
	float dots=mix(1.0,smoothstep(0.5,0.28,max(g.x,g.y))*1.35,clamp(1.0-fwidth(UV.y*34.0)*1.6,0.0,1.0));
	ALBEDO=c*dots*gain+vec3(0.004,0.005,0.008);
}"""
	for s in [-1.0,1.0]:
		var pm=PlaneMesh.new()
		pm.size=Vector2(17.6,3.15)
		pm.orientation=PlaneMesh.FACE_Z
		var sm=ShaderMaterial.new()
		sm.shader=sh
		sm.set_shader_parameter("tex",tex)
		sm.set_shader_parameter("part",17.6/3.15*128.0/wide)
		var q=MeshInstance3D.new()
		q.mesh=pm
		q.material_override=sm
		q.position=Vector3(-.6,0,s*6.62)
		if s<0: q.rotation.y=PI
		add_child(q)
		screens.append(sm)
		world.bx(self,Vector3(18.1,3.65,.9),Vector3(-.6,0,s*6.12),dark)
	speed=6.0/(3.15*wide/128.0)
	for g in find_children("*","GeometryInstance3D",true,false): g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position=home
var speed:=.1
func _process(dt):
	t+=dt
	position=home+Vector3(sin(t*.031)*22.0,sin(t*.11)*1.6,cos(t*.027)*16.0)
	rotation.z=sin(t*.17)*.02
	for m in screens: m.set_shader_parameter("shift",fposmod(t*speed,1.0))
	for p in props: p.rotation.x=t*17.0
