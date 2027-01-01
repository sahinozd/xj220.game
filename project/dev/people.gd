extends SceneTree
# twelve people with four movements each -> baked/people/<name>.res (mesh) + movement pictures
const WHO=["Male_Adult_01","Male_Adult_03","Male_Adult_05","Male_Adult_08","Male_Adult_11","Male_Adult_14","Female_Adult_01","Female_Adult_03","Female_Adult_05","Female_Adult_08","Female_Adult_11","Female_Adult_14"]
const F=16; const W=1024
func turn(sk,b,B:Basis): # gives a bone this direction in the body's space
	var p=sk.get_bone_parent(b)
	sk.set_bone_pose_rotation(b,(sk.get_bone_global_pose(p).basis.inverse()*B.orthonormalized()).get_rotation_quaternion()); sk.force_update_all_bone_transforms()
# which way elbow, palm and fingers bend, read from the model at rest (bones lie along their own x, joints bend around z)
func joints(sk,s:String)->Dictionary:
	var J={"clav":sk.find_bone("Bip01 %s Clavicle"%s),"up":sk.find_bone("Bip01 %s UpperArm"%s),"fore":sk.find_bone("Bip01 %s Forearm"%s),"hand":sk.find_bone("Bip01 %s Hand"%s),"fingers":[]}
	var u=sk.get_bone_global_pose(J.up).basis; var f=sk.get_bone_global_pose(J.fore).basis; J.elbow=signf(u.x.cross(f.x).dot(u.z))
	var k=sk.get_bone_global_pose(sk.find_bone("Bip01 %s Finger2"%s)).basis; var tip=sk.get_bone_global_pose(sk.find_bone("Bip01 %s Finger22"%s)).basis
	J.palm=signf((tip.x-k.x).dot(sk.get_bone_global_pose(J.hand).basis.y)); J.curl=signf(k.x.cross(tip.x).dot(k.z))
	for n in 5: for q in 3: J.fingers.append([sk.find_bone("Bip01 %s Finger%d%s"%[s,n,"" if q==0 else str(q)]),([.35,.5,.6] if n==0 else [1.15,1.5,1.0])[q]])
	return J
# an arm: shoulder rises with it, the elbow only bends around its hinge, the forearm shares the turn of the hand
func arm(sk,J:Dictionary,side:float,u:Vector3,f:Vector3,palm:Vector3,fist:float):
	u=u.normalized(); f=f.normalized()
	var lift=smoothstep(-.35,1.0,u.y)*.62
	turn(sk,J.clav,Basis(Vector3(0,0,1),lift*side)*sk.get_bone_global_pose(J.clav).basis)
	var z=u.cross(f).normalized()*J.elbow
	turn(sk,J.up,Basis(u,z.cross(u),z))
	var F=Basis(f,z.cross(f),z); var y=(palm-f*palm.dot(f)).normalized()*J.palm
	turn(sk,J.fore,Basis(f,F.y.signed_angle_to(y,f)*.5)*F)
	turn(sk,J.hand,Basis(f,y,f.cross(y)))
	for q in J.fingers: sk.set_bone_pose_rotation(q[0],sk.get_bone_pose_rotation(q[0])*Quaternion(Vector3(0,0,1),J.curl*q[1]*fist))
	sk.force_update_all_bone_transforms()
func lean(sk,name,ax:Vector3,ang:float): # turns a bone around an axis of the body
	var b=sk.find_bone(name); if b<0: return
	var g=sk.get_bone_global_pose(b); var B=Basis(ax,ang)*g.basis; var p=sk.get_bone_parent(b)
	sk.set_bone_pose_rotation(b,(sk.get_bone_global_pose(p).basis.inverse()*B).get_rotation_quaternion()); sk.force_update_all_bone_transforms()
# per arm: upper arm, forearm, where the palm looks, fist 0-1 (left side; x is mirrored for the right), sway, nod, hop
func pose(mv:int,t:float)->Dictionary:
	var a=TAU*t; var hang=[Vector3(.13,-.98,-.03),Vector3(.05,-.96,.20),Vector3(-1,0,-.15),.15]
	match mv:
		0: # two claps per round
			var o=0.5+0.5*cos(a*2.0)
			var c=[Vector3(.15+.14*o,-.80,.42),Vector3(lerpf(-.86,-.38,o),.36+.06*o,.80),Vector3(-1,0,0),0.0]
			return {"L":c,"R":c,"sway":.03*sin(a),"twist":.05*sin(a),"nod":.05*sin(a*2),"hop":.012*maxf(0,sin(a*2))}
		1: # both fists pumping above the head, jumping
			var l=0.5+0.5*sin(a*2.0); var r=0.5+0.5*sin(a*2.0-.5)
			var up=func(p): return [Vector3(.80,.30,.30).lerp(Vector3(.46,.88,.12),p),Vector3(.02,.96,.26).lerp(Vector3(.10,.98,.10),p),Vector3(-.25,0,1),.95]
			return {"L":up.call(l),"R":up.call(r),"sway":.05*sin(a),"twist":.10*sin(a),"nod":-.12+.05*sin(a*2),"hop":.13*maxf(0,sin(a*2))}
		2: # relaxed: shifts weight, looks along the track
			var h=hang.duplicate(); h[1]=Vector3(.05,-.95,.24+.04*sin(a))
			return {"L":h,"R":hang,"sway":.035*sin(a),"twist":.22*sin(a),"nod":.04*sin(a*2),"hop":0.0}
	# waving with one arm: the elbow stays out, only the forearm swings
	var w=sin(a*2.0)
	return {"L":hang,"R":[Vector3(.80,.42+.04*w,.26),Vector3(.02+.34*w,.95,.16),Vector3(0,0,1),.08],"sway":.05*sin(a),"twist":.08*sin(a),"nod":-.05,"hop":.02*maxf(0,sin(a*2))}
func _initialize(): _go()
func _go():
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://baked/people"))
	var sh=load("res://shaders/people.gdshader")
	var only=OS.get_cmdline_user_args() # names after -- : only these people
	for w in WHO:
		if not only.is_empty() and not (w in only): continue
		var sc=(load("res://assets/people/%s.fbx"%w) as PackedScene).instantiate(); root.add_child(sc); await process_frame
		var sk:Skeleton3D=sc.find_children("*","Skeleton3D",true,false)[0]
		if w==WHO[0]:
			var names=[]; for i in sk.get_bone_count(): names.append(sk.get_bone_name(i))
			print(names)
		var mi:MeshInstance3D=null
		for m in sc.find_children("*","MeshInstance3D",true,false): if m.skin!=null: mi=m
		# lighter meshes first; the corners that remain get a place in the pictures
		var parts=[]; var total=0; var tris=0; var im=ImporterMesh.new()
		for s in mi.mesh.get_surface_count():
			var a=mi.mesh.surface_get_arrays(s); var nm=String(mi.mesh.surface_get_material(s).resource_name); var kind="head" if nm.ends_with("head") else ("opacity" if nm.ends_with("opacity") else "body")
			var o=[]; o.resize(Mesh.ARRAY_MAX); for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX]: o[k]=a[k]
			var t=ImporterMesh.new(); t.add_surface(Mesh.PRIMITIVE_TRIANGLES,o); t.generate_lods(60,25,[]); var best=a[Mesh.ARRAY_INDEX]; var want=best.size()*(0.42 if kind!="opacity" else 0.9)
			for l in t.get_surface_lod_count(0):
				var ix=t.get_surface_lod_indices(0,l); if ix.size()>=want*0.8: best=ix
			var remap={}; var keep=PackedInt32Array(); var idx=PackedInt32Array()
			for i in best:
				if not remap.has(i): remap[i]=keep.size(); keep.append(i)
				idx.append(remap[i])
			var n=a[Mesh.ARRAY_BONES].size()/a[Mesh.ARRAY_VERTEX].size(); var P={"V":PackedVector3Array(),"N":PackedVector3Array(),"U":PackedVector2Array(),"B":[],"n":n,"first":total}
			for i in keep:
				P.V.append(a[Mesh.ARRAY_VERTEX][i]); P.N.append(a[Mesh.ARRAY_NORMAL][i]); P.U.append(a[Mesh.ARRAY_TEX_UV][i]); var bw=[]
				for q in n: if a[Mesh.ARRAY_WEIGHTS][i*n+q]>0: bw.append(a[Mesh.ARRAY_BONES][i*n+q]); bw.append(a[Mesh.ARRAY_WEIGHTS][i*n+q])
				P.B.append(bw)
			var m=ShaderMaterial.new(); m.shader=sh; m.set_shader_parameter("tex",load("res://assets/people/%s_%s.png"%[w,kind])); m.set_shader_parameter("cut",0.4 if kind=="opacity" else 0.0); m.set_shader_parameter("first",total)
			P.m=m; P.idx=idx; total+=keep.size(); tris+=idx.size()/3; parts.append(P)
		var rows=int(ceil(float(total)/W)); var H=rows*F*4; var mv_im=Image.create(W,H,false,Image.FORMAT_RGBH); var n_im=Image.create(W,H,false,Image.FORMAT_RGB8)
		var rest=[]; for i in sk.get_bone_count(): rest.append([sk.get_bone_pose_rotation(i),sk.get_bone_pose_position(i)])
		var hinge={"L":joints(sk,"L"),"R":joints(sk,"R")}
		for mv in 4:
			for f in F:
				for i in rest.size(): sk.set_bone_pose_rotation(i,rest[i][0])
				sk.force_update_all_bone_transforms(); var po=pose(mv,float(f)/F)
				lean(sk,"Bip01 Spine1",Vector3(0,0,1),po.sway); lean(sk,"Bip01 Spine1",Vector3(0,1,0),po.twist); lean(sk,"Bip01 Head",Vector3(1,0,0),po.nod); lean(sk,"Bip01 Head",Vector3(0,1,0),po.twist*.8)
				for side in [["L",1.0],["R",-1.0]]:
					var v=Vector3(side[1],1,1); var q=po[side[0]]
					arm(sk,hinge[side[0]],side[1],q[0]*v,q[1]*v,q[2]*v,q[3])
				var pal=[]
				for i in mi.skin.get_bind_count():
					var bi=mi.skin.get_bind_bone(i); if bi<0: bi=sk.find_bone(mi.skin.get_bind_name(i))
					pal.append(sk.get_bone_global_pose(bi)*mi.skin.get_bind_pose(i))
				for P in parts:
					for i in P.V.size():
						var p=Vector3.ZERO; var nn=Vector3.ZERO; var bw=P.B[i]
						for q in range(0,bw.size(),2): p+=pal[bw[q]]*P.V[i]*bw[q+1]; nn+=pal[bw[q]].basis*P.N[i]*bw[q+1]
						p.y+=po.hop; nn=nn.normalized(); var id=P.first+i; var y=(mv*F+f)*rows+id/W
						mv_im.set_pixel(id%W,y,Color(p.x,p.y,p.z)); n_im.set_pixel(id%W,y,Color(nn.x*.5+.5,nn.y*.5+.5,nn.z*.5+.5))
						if mv==2 and f==0: P.V0=P.get("V0",PackedVector3Array()); P.V0.append(p)
		var t1=ImageTexture.create_from_image(mv_im); var t2=ImageTexture.create_from_image(n_im)
		for P in parts:
			P.m.set_shader_parameter("moves",t1); P.m.set_shader_parameter("turns",t2); P.m.set_shader_parameter("wide",W); P.m.set_shader_parameter("rows",rows)
			var o=[]; o.resize(Mesh.ARRAY_MAX); o[Mesh.ARRAY_VERTEX]=P.V0; o[Mesh.ARRAY_NORMAL]=P.N; o[Mesh.ARRAY_TEX_UV]=P.U; o[Mesh.ARRAY_INDEX]=P.idx; im.add_surface(Mesh.PRIMITIVE_TRIANGLES,o,[],{},P.m)
		im.generate_lods(60,25,[]); var me:ArrayMesh=im.get_mesh(); for s in me.get_surface_count(): me.surface_set_material(s,parts[s].m)
		me.custom_aabb=AABB(Vector3(-1,-.1,-1),Vector3(2,2.6,2))
		print(w," corners ",total," tris ",tris," saved ",ResourceSaver.save(me,"res://baked/people/%s.res"%w,ResourceSaver.FLAG_COMPRESS)); sc.free()
	quit()
