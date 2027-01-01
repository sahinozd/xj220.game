extends SceneTree
func _initialize():
	for n in ["Male_Adult_01","Female_Adult_11"]:
		var sc=(load("res://assets/people/%s.fbx"%n) as PackedScene).instantiate()
		for m in sc.find_children("*","MeshInstance3D",true,false):
			for s in m.mesh.get_surface_count(): print(n," ",m.name," ",m.mesh.surface_get_material(s).resource_name," tris ",m.mesh.surface_get_array_index_len(s)/3," skin ",m.skin!=null," aabb ",m.get_aabb()," xf ",m.transform)
		for k in sc.find_children("*","Skeleton3D",true,false):
			var o=[]; for b in k.get_bone_count(): if k.get_bone_name(b).contains("Arm") or k.get_bone_name(b).contains("arm") or k.get_bone_name(b).contains("Hand") or k.get_bone_name(b).contains("Head"): o.append(k.get_bone_name(b)+str(k.get_bone_global_rest(b).origin.snapped(Vector3.ONE*.01)))
			print(k.transform.basis.get_scale()," ",o)
	quit()
