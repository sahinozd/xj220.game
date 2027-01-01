class_name Driver extends Node3D
# A racing driver in suit, gloves, boots and helmet. The movements were recorded from real people (Microsoft Rocketbox).
const WHO=["driver3","driver6","driver2"]
const ACTS=[["cheer1","cheer4","clap1","cheer2"],["clap2","cheer3","idle","cheer5"],["cheer5","look","clap1","cheer3"]] # first, second and third place
var ap:AnimationPlayer
var acts:=[]
var n:=0
func setup(W,place:int,c,number:int):
	var hex:Color=c.hex
	var second=Color("#f2f2ee") if hex.get_luminance()<.45 else Color("#15181d")
	var trim=Color("#d4a017") if place==0 else (Color("#15181d") if second.r>.5 else Color("#c81e28"))
	var fig=(load("res://baked/drivers/%s.scn"%WHO[place]) as PackedScene).instantiate(); add_child(fig)
	var body:MeshInstance3D=fig.get_node("Skeleton3D/Body"); var id=WHO[place].substr(6)
	for s in body.mesh.get_surface_count():
		var nm=body.mesh.surface_get_name(s); var m=ShaderMaterial.new(); m.shader=load("res://shaders/suit.gdshader")
		for q in [["tex",load("res://assets/drivers/d%s_%s_color.png"%[id,nm])],["nor",load("res://assets/drivers/d%s_%s_normal.png"%[id,nm])],["head",nm=="head"],["main_col",hex],["second",second],["trim",trim],["chest",badge(W,c.name,number,second)]]: m.set_shader_parameter(q[0],q[1])
		body.set_surface_override_material(s,m)
	body.custom_aabb=AABB(Vector3(-1.3,-.3,-1.3),Vector3(2.6,2.9,2.6))
	var sk:Skeleton3D=fig.get_node("Skeleton3D"); var b=sk.find_bone("Bip01 Head")
	var at=BoneAttachment3D.new(); sk.add_child(at); at.bone_idx=b
	var hat=helmet(hex,second,trim); at.add_child(hat); hat.transform=sk.get_bone_global_rest(b).affine_inverse()*Transform3D(Basis(Vector3.RIGHT,.03),Vector3(0,1.700,.026))
	ap=AnimationPlayer.new(); fig.add_child(ap); ap.add_animation_library("",load("res://baked/drivers/moves.res")); ap.playback_default_blend_time=.55
	acts=ACTS[place]; ap.play(acts[0]); ap.seek([0.0,1.3,2.2][place],true); next=[7.5,8.5,6.0][place]
	return self
var t:=0.0
var next:=7.0
func _process(dt):
	t+=dt
	if t>next: n+=1; next=t+[7.5,6.0,8.0][n%3]; ap.play(acts[n%acts.size()])
func badge(W,who:String,number:int,ink:Color)->ViewportTexture: # front and back of the suit in one picture
	var vp=SubViewport.new(); vp.size=Vector2i(512,1024); vp.transparent_bg=true; vp.disable_3d=true; vp.render_target_update_mode=SubViewport.UPDATE_ONCE; add_child(vp)
	var f:Font=load("res://assets/fonts/ChakraPetch-700italic.woff2"); var f2:Font=load("res://assets/fonts/ChakraPetch-700.woff2")
	var c=Control.new(); c.size=Vector2(512,1024); vp.add_child(c)
	c.draw.connect(func():
		var mid=func(s,y,fs,F,col): c.draw_string(F,Vector2(0,y),s,HORIZONTAL_ALIGNMENT_CENTER,512,fs,col)
		mid.call("XJ 220",150,112,f,ink); mid.call("RACING",205,40,f2,ink)
		c.draw_rect(Rect2(40,270,180,74),Color("#c81e28")); c.draw_string(f2,Vector2(40,322),"VELOX",HORIZONTAL_ALIGNMENT_CENTER,180,44,Color.WHITE)
		c.draw_rect(Rect2(292,270,180,74),Color("#123a7a")); c.draw_string(f2,Vector2(292,322),"APEX",HORIZONTAL_ALIGNMENT_CENTER,180,44,Color.WHITE)
		mid.call(who.to_upper(),592,58,f2,ink); mid.call(str(number),860,270,f,ink); mid.call("XJ 220",970,70,f,ink))
	return vp.get_texture()
static func helmet(hex:Color,second:Color,trim:Color)->MeshInstance3D:
	var st=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var A=72; var E=44
	for j in E+1:
		var e=lerpf(-.5,.5,float(j)/E)*PI
		for i in A+1:
			var a=float(i)/A*TAU; var d=Vector3(sin(a)*cos(e),sin(e),cos(a)*cos(e))
			var q=func(x,n): return signf(x)*pow(absf(x),n)
			var p=Vector3(q.call(d.x,.92)*.130,q.call(d.y,.95)*.142,q.call(d.z,.95)*.158)
			var fr=maxf(0.0,d.z); var low=smoothstep(.02,-.07,p.y)
			p.z+=low*fr*.030*(1.0-smoothstep(.45,1.0,absf(d.x))) # chin bar
			p.x*=1.0-.10*smoothstep(-.02,-.13,p.y)
			p.z-=.010*smoothstep(.10,.06,absf(p.y-.085))*smoothstep(-.4,-.8,d.z) # lip at the back
			if absf(a if a<PI else a-TAU)<1.22 and p.y>-.028 and p.y<.066: p+=d*.0035 # the visor lies on the shell
			if p.y<-.118: var k=smoothstep(-.118,-.142,p.y); p=Vector3(p.x*(1.0-.25*k)*1.12,-.118+.02*k,p.z*(1.0-.25*k)*1.06)
			st.add_vertex(p)
	for j in E:
		for i in A:
			var a=j*(A+1)+i; for v in [a,a+A+1,a+1,a+1,a+A+1,a+A+2]: st.add_index(v)
	st.generate_normals()
	var m=ShaderMaterial.new(); m.shader=Shader.new()
	m.shader.code="shader_type spatial; render_mode cull_disabled; uniform vec3 a:source_color; uniform vec3 b:source_color; uniform vec3 t:source_color; varying vec3 p; void vertex(){p=VERTEX;} float s(float v,float e){return smoothstep(e-.0012,e+.0012,v);} void fragment(){ float az=abs(atan(p.x,p.z)); float y=p.y; vec3 c=a; float sweep=y-.005-.055*smoothstep(1.0,2.6,az); c=mix(c,b,s(sweep,.055)); c=mix(c,t,s(sweep,.045)*(1.0-s(sweep,.055))); c=mix(c,b,1.0-s(y,-.070)); c=mix(c,t,(1.0-s(y,-.062))*s(y,-.070)); c=mix(c,a,1.0-s(abs(p.x),.020)*s(y,.05)); if(y<.06) c=mix(c,c,0.0); float eye=(1.0-smoothstep(1.16,1.19,az))*s(y,-.022)*(1.0-s(y,.060)); float seal=(1.0-smoothstep(1.21,1.24,az))*s(y,-.028)*(1.0-s(y,.066)); c=mix(c,vec3(.01),seal); float pivot=1.0-smoothstep(.010,.012,length(vec2((az-1.33)*.13,y-.018))); c=mix(c,vec3(.06),pivot); if(p.z>.1&&y<-.045&&y>-.060&&abs(p.x)<.035&&fract(p.x*90.0)<.6) c=vec3(.01); if(y<-.112) c=vec3(.015); if(!FRONT_FACING) c=vec3(.01); ALBEDO=mix(c,vec3(.008,.010,.014),eye); ROUGHNESS=mix(.16,.04,eye); METALLIC=0.0; SPECULAR=mix(.5,.9,eye); CLEARCOAT=1.0; CLEARCOAT_ROUGHNESS=.04; }"
	for q in [["a",hex],["b",second],["t",trim]]: m.set_shader_parameter(q[0],q[1])
	var o=MeshInstance3D.new(); o.mesh=st.commit(); o.material_override=m; return o
