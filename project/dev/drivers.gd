extends SceneTree
# racing drivers for the rostrum: three figures in overalls with recorded movements -> baked/drivers/
# every corner also gets its place on the body, so that the shader can draw the race suit
const MOVES={"cheer1":["m_cheer_01",0.0,10.0],"cheer2":["m_cheer_02",0.0,10.0],"cheer3":["m_cheer_03",0.0,99.0],"cheer4":["m_cheer_04",0.0,99.0],"cheer5":["m_cheer_05",0.0,99.0],"clap1":["m_claphands_01",0.0,99.0],"clap2":["m_claphands_02",0.0,99.0],"idle":["m_idle_neutral_01",0.0,99.0],"look":["m_idle_look_around_01",0.0,99.0]}
func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://baked/drivers"))
	for n in ["driver2","driver3","driver6"]: figure(n)
	var lib=AnimationLibrary.new()
	for m in MOVES:
		var sc=(load("res://assets/drivers/%s.fbx"%MOVES[m][0]) as PackedScene).instantiate(); var A:Animation=sc.find_children("*","AnimationPlayer",true,false)[0].get_animation("Take 001"); var B=Animation.new()
		B.length=minf(A.length,MOVES[m][2]); B.loop_mode=Animation.LOOP_PINGPONG if m.begins_with("cheer") else Animation.LOOP_LINEAR
		for t in A.get_track_count():
			var path=String(A.track_get_path(t)); var kind=A.track_get_type(t)
			if not path.begins_with("Skeleton3D:") or (kind==Animation.TYPE_POSITION_3D and path!="Skeleton3D:Bip01") or kind==Animation.TYPE_SCALE_3D: continue
			var q=B.add_track(kind); B.track_set_path(q,NodePath(path))
			var last=-1.0
			for k in A.track_get_key_count(t):
				var at=A.track_get_key_time(t,k)
				if at>B.length or (at-last<.045 and k>0): continue # 20 moments a second are plenty
				B.track_insert_key(q,at,A.track_get_key_value(t,k)); last=at
		lib.add_animation(m,B); sc.free()
	print("moves ",ResourceSaver.save(lib,"res://baked/drivers/moves.res",ResourceSaver.FLAG_COMPRESS)); quit()
func along(p:Vector3,a:Vector3,b:Vector3)->float: return clampf((p-a).dot(b-a)/(b-a).length_squared(),0,1)
func figure(n:String):
	var sc=(load("res://assets/drivers/%s.fbx"%n) as PackedScene).instantiate()
	var sk:Skeleton3D=sc.find_children("*","Skeleton3D",true,false)[0]; var mi:MeshInstance3D=null
	for m in sc.find_children("*","MeshInstance3D",true,false): if m.skin!=null: mi=m
	var at=func(b): return sk.get_bone_global_rest(sk.find_bone("Bip01 "+b)).origin
	if n=="driver3": for b in ["Head","Neck","Spine2","Pelvis","L UpperArm","L Forearm","L Hand","L Finger2","L Thigh","L Calf","L Foot","L Toe0"]: print(b," ",at.call(b))
	var me=ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var nm=String(mi.mesh.surface_get_material(s).resource_name)
		if not (nm.ends_with("body") or nm.ends_with("head")): continue
		var a=mi.mesh.surface_get_arrays(s); var V=a[Mesh.ARRAY_VERTEX]; var P=PackedFloat32Array(); var Q=PackedFloat32Array(); var w=a[Mesh.ARRAY_BONES].size()/V.size()
		for i in V.size():
			var best=0; for q in w: if a[Mesh.ARRAY_WEIGHTS][i*w+q]>a[Mesh.ARRAY_WEIGHTS][i*w+best]: best=q
			var bi=a[Mesh.ARRAY_BONES][i*w+best]; var b=mi.skin.get_bind_bone(bi); var bn=String(mi.skin.get_bind_name(bi)) if b<0 else sk.get_bone_name(b)
			var p:=Vector3(V[i].x,V[i].z,-V[i].y); # the figures are stored lying down
			var sd="L" if p.x>0 else "R"; var arm=0.0; var leg=0.0; var out=0.0
			if bn.contains("UpperArm") or bn.contains("Forearm") or bn.contains("Hand") or bn.contains("Finger"):
				var A=at.call(sd+" UpperArm"); var B=at.call(sd+" Forearm"); var C=at.call(sd+" Hand"); var D=at.call(sd+" Finger2")
				arm=.001+along(p,A,B)+along(p,B,C)+along(p,C,C+(C-B).normalized()*.2); var ax=(C-A).normalized(); var up=(Vector3.UP-ax*ax.y).normalized(); var r=p-A; r-=ax*r.dot(ax); out=r.normalized().dot(up)
			elif bn.contains("Thigh") or bn.contains("Calf") or bn.contains("Foot") or bn.contains("Toe"):
				var A=at.call(sd+" Thigh"); var B=at.call(sd+" Calf"); var C=at.call(sd+" Foot")
				leg=.001+along(p,A,B)+along(p,B,C)+(1.0 if bn.contains("Foot") or bn.contains("Toe") else 0.0); var ax=(C-A).normalized(); var r=p-A; r-=ax*r.dot(ax); out=r.normalized().x*signf(p.x)
			P.append_array([p.x,p.y,p.z,0]); Q.append_array([arm,leg,out,0])
		var o=[]; o.resize(Mesh.ARRAY_MAX)
		for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]: o[k]=a[k]
		o[Mesh.ARRAY_CUSTOM0]=P; o[Mesh.ARRAY_CUSTOM1]=Q
		var fl=(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)|(Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if w==8 else 0)
		me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,o,[],{},fl); me.surface_set_name(me.get_surface_count()-1,"body" if nm.ends_with("body") else "head")
	var root=Node3D.new(); root.name=n; var s2:Skeleton3D=sk.duplicate(0); for c in s2.get_children(): s2.remove_child(c); c.free()
	s2.name="Skeleton3D"; root.add_child(s2); s2.owner=root; var m2=MeshInstance3D.new(); m2.name="Body"; m2.mesh=me; m2.skin=mi.skin; s2.add_child(m2); m2.owner=root; m2.skeleton=NodePath("..")
	var ps=PackedScene.new(); ps.pack(root); print(n," ",ResourceSaver.save(ps,"res://baked/drivers/%s.scn"%n,ResourceSaver.FLAG_COMPRESS))
