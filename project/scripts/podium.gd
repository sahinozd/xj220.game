class_name Podium extends Node3D
# The winners' rostrum: after every race the first three step up in front of the grandstand and get their trophies.
var on:=false
var t:=0.0
var mid:=Vector3.ZERO
var out:=Vector3.ZERO # towards the stand
var along:=Vector3.ZERO
const WHO=["Male_Adult_05","Male_Adult_11","Female_Adult_08","Male_Adult_01","Female_Adult_11","Male_Adult_14"]
func setup(g,first:Array):
	on=true
	var W=g.world
	var f=g.T.frame(55.0)
	var sd=float(g.T.d.standSide)
	out=f.r*sd
	along=f.t
	mid=f.p+f.r*sd*2.6
	var face=Basis.looking_at(out,Vector3.UP) # local +z looks to the middle of the road, where the camera stands
	var root=Node3D.new()
	root.transform=Transform3D(face,mid+Vector3(0,-.02,0))
	add_child(root)
	var white=W.plain(Color(.90,.90,.88),0.0,.45)
	var dark=W.plain(Color(.07,.08,.10),.3,.5)
	W.bx(root,Vector3(8.4,.16,3.6),Vector3(0,.08,0),dark)
	var cols=[Color("#e2b23c"),Color("#c6ccd4"),Color("#b9743c")]
	var tall=[1.05,.72,.48]
	var xs=[0.0,-2.15,2.15]
	var used=[]
	for i in mini(3,first.size()):
		var h=tall[i]
		W.bx(root,Vector3(2.05,h,1.9),Vector3(xs[i],.16+h*.5,0),white)
		W.bx(root,Vector3(2.05,.05,1.9),Vector3(xs[i],.16+h+.02,0),W.plain(cols[i],.6,.35))
		var num=W.plain(Color.WHITE,0.0,.5)
		num.albedo_texture=W.panel_tex(str(i+1),"#e6e6e1","#14171d",128,128,112)
		W.face(root,Vector2(.46,.46),Vector3(xs[i],.16+h*.5,.956),num)
		# the driver, waving
		var face_of=int(first[i].id)*5%WHO.size()
		while face_of in used: face_of=(face_of+1)%WHO.size() # never the same person twice
		used.append(face_of)
		var me:Mesh=load("res://baked/people/%s.res"%WHO[face_of])
		for s in me.get_surface_count():
			var m=me.surface_get_material(s)
			if not (m in W.people_mats): W.people_mats.append(m)
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=me
		mm.instance_count=1
		mm.set_instance_transform(0,Transform3D())
		mm.set_instance_custom_data(0,Color(.3*i,[.25,.75,0.0][i],.35*i,.5))
		var man=MultiMeshInstance3D.new()
		man.multimesh=mm
		man.position=Vector3(xs[i],.16+h+.045,.05)
		man.custom_aabb=AABB(Vector3(-1.2,-.2,-1.2),Vector3(2.4,2.8,2.4))
		root.add_child(man)
		root.add_child(cup(cols[i],Vector3(xs[i]+.62,.16+h+.045,.55),[1.0,.8,.7][i]))
	# wall with sponsors behind
	W.bx(root,Vector3(9.4,3.6,.10),Vector3(0,1.9,-1.95),dark)
	for i in 6: W.face(root,Vector2(3.0,1.0),Vector3(-3.05+(i%3)*3.05,2.95-(i/3)*1.12,-1.89),W.poster(W.POSTERS[i]))
	var t2=W.plain(Color.WHITE,0.0,.5)
	t2.albedo_texture=W.panel_tex(String(g.T.d.name).to_upper()+"   ·   "+String(g.T.d.country).to_upper(),"#b3121f","#f4f1e8",2048,100,66)
	W.face(root,Vector2(9.2,.45),Vector3(0,3.62,-1.88),t2)
	# the winner's car next to it, the others out of the way
	for c in g.cars: c.node.visible=false
	for i in mini(2,first.size()):
		var c=first[i]
		c.node.visible=true
		c.node.position=mid+along*(-7.4 if i==0 else 7.4)-out*1.1+Vector3(0,.02,0)
		c.node.position.y=g.T.frame(55.0-7.4 if i==0 else 55.0+7.4).p.y+.02
		c.node.basis=Basis.looking_at(out,Vector3.UP).rotated(Vector3.UP,.55 if i==0 else -.55)
	for q in 160: confetti(root,q,W)
	if W.B.night or W.B.sun_e<1.0:
		var l=SpotLight3D.new()
		l.position=Vector3(0,5.5,7.5)
		l.rotation.x=-.55
		l.spot_range=20
		l.spot_angle=42
		l.light_energy=16.0 if W.B.night else 7.0
		root.add_child(l)
	W.cheer(1.0)
func cup(c:Color,at:Vector3,k:float)->MeshInstance3D: # a turned silver, gold or bronze trophy
	var prof=[[0,0],[.15,0],[.15,.05],[.05,.09],[.035,.20],[.05,.24],[.15,.32],[.19,.46],[.20,.58],[.18,.58],[.12,.34],[0,.28]]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in prof.size():
		for q in 25:
			var a=q*TAU/24
			st.add_vertex(Vector3(cos(a)*prof[i][0],prof[i][1],sin(a)*prof[i][0]))
	for i in prof.size()-1:
		for q in 24:
			var a=i*25+q
			for v in [a,a+25,a+1,a+1,a+25,a+26]: st.add_index(v)
	st.generate_normals()
	var m=StandardMaterial3D.new()
	m.albedo_color=c
	m.metallic=.95
	m.roughness=.18
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var o=MeshInstance3D.new()
	o.mesh=st.commit()
	o.material_override=m
	o.position=at
	o.scale=Vector3.ONE*k
	return o
var bits=[]
func confetti(root,q:int,W):
	var m=MeshInstance3D.new()
	var b=QuadMesh.new()
	b.size=Vector2(.05,.075)
	m.mesh=b
	var mat=W.plain([Color("#e8b04a"),Color("#f4f1e8"),Color("#b3121f"),Color("#1478d4")][q%4],0.0,.5)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)
	bits.append([m,Vector3(randf_range(-4.5,4.5),randf_range(1.0,6.5),randf_range(-1.6,2.6)),randf_range(.5,1.0),randf()*TAU])
func _process(dt):
	t+=dt
	for b in bits:
		var p:Vector3=b[1]
		p.y=fposmod(p.y-t*b[2]*.9,6.0)+.12
		p.x+=sin(t*1.3+b[3])*.25
		b[0].position=p
		b[0].rotation=Vector3(t*3.0*b[2]+b[3],t*2.0+b[3],b[3])
func look(cam:Camera3D,dt:float):
	var a=sin(t*.22)*.42
	var d=9.6-minf(t,5.0)*.42
	var from=-out*cos(a)*d+along*sin(a)*d
	cam.look_at_from_position(mid+from+Vector3(0,2.15,0),mid+Vector3(0,1.75,0))
	cam.fov=40
