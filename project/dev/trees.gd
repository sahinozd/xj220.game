extends SceneTree
# prepares every tree: near and middle mesh with a random number per leaf cluster, and photographs from eight sides for far away
const SRC=[["small_a","tree_small_02",0,1.0],["island","island_tree_01",0,1.0],["small_b","island_tree_02",0,1.0],["small_c","island_tree_03",0,1.0],["jacaranda","jacaranda_tree",0,1.0],["fir_a","fir_tree_01",0,1.0],["fir_b","fir_tree_01",1,1.0],["fir_c","fir_tree_01",2,1.0],["datepalm","",0,11.0],["coconut","",0,12.5],["arabpalm","",0,10.0],["banana","",0,2.2]]
func _initialize(): _go()
func hashed(a:Array,leaf:bool,sd:int)->Array:
	var V=a[Mesh.ARRAY_VERTEX]; var n=V.size(); var ix=a[Mesh.ARRAY_INDEX]; var par=PackedInt32Array(); par.resize(n); for i in n: par[i]=i
	if leaf:
		var find=func(x:int)->int:
			while par[x]!=x: par[x]=par[par[x]]; x=par[x]
			return x
		for t in range(0,ix.size(),3):
			var r0=find.call(ix[t]); var r1=find.call(ix[t+1]); if r0!=r1: par[r1]=r0
			var r2=find.call(ix[t+2]); r0=find.call(r0); if r0!=r2: par[r2]=r0
	var old=a[Mesh.ARRAY_COLOR]; var c=PackedColorArray(); c.resize(n); var seen={}
	for i in n:
		var g=0.0
		if leaf:
			var r=i; while par[r]!=r: r=par[r]
			g=float(Track.h2(r,sd)); seen[r]=1
		c[i]=Color(old[i].r if old else 1.0,g,0)
	a[Mesh.ARRAY_COLOR]=c; if leaf: print("   leaf clusters ",seen.size()," tris ",ix.size()/3)
	return a
func _go():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://baked/trees"))
	var vp=SubViewport.new(); vp.size=Vector2i(512,512); vp.transparent_bg=true; vp.own_world_3d=true; vp.msaa_3d=Viewport.MSAA_8X; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var cam=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; vp.add_child(cam); cam.current=true; var info={}
	for e in SRC:
		var L=[[],[]] # per level: surfaces [arrays, leaf, texture path]
		if e[1]!="":
			var sc=(load("res://assets/ph/%s/%s.gltf"%[e[1],e[1]]) as PackedScene).instantiate(); var l0=[]
			for m in sc.find_children("*","MeshInstance3D",true,false): if m.name.ends_with("_L0"): l0.append(String(m.name).trim_suffix("_L0"))
			for m in sc.find_children("*","MeshInstance3D",true,false):
				for q in 2:
					if m.name==l0[e[2]]+"_L%d"%q:
						for s in m.mesh.get_surface_count():
							var o=m.mesh.surface_get_material(s); var leaf=o.resource_name.contains("leaves") or o.resource_name.contains("twig")
							L[q].append([hashed(m.mesh.surface_get_arrays(s),leaf,s+1),leaf,"res://assets/leaf/%s.png"%o.resource_name if leaf else o.albedo_texture.resource_path])
			sc.free()
		else:
			var sc=(load("res://assets/palms/%s.glb"%e[0]) as PackedScene).instantiate(); var bb=AABB(); var first=true; var ms=[]
			for m in sc.find_children("*","MeshInstance3D",true,false):
				var x=m.transform; var p=m.get_parent()
				while p!=sc and p!=null: x=p.transform*x; p=p.get_parent()
				x=sc.transform*x; ms.append([m,x]); var b=x*m.get_aabb(); bb=b if first else bb.merge(b); first=false
			var k=float(e[3])/bb.size.y; var ce=bb.get_center()
			# the foot of the trunk goes to the middle
			var foot=Vector3.ZERO; var fn=0
			for m in ms: for s in m[0].mesh.get_surface_count(): for v in m[0].mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]: var w=m[1]*v; if w.y<bb.position.y+bb.size.y*.04: foot+=w; fn+=1
			foot/=maxi(1,fn); foot.y=bb.position.y
			for m in ms:
				for s in m[0].mesh.get_surface_count():
					var o=m[0].mesh.surface_get_material(s); var a=m[0].mesh.surface_get_arrays(s); var leaf=o.transparency!=0; var V=a[Mesh.ARRAY_VERTEX]; var N=a[Mesh.ARRAY_NORMAL]; var C=PackedColorArray(); var nb=m[1].basis.inverse().transposed()
					for i in V.size():
						V[i]=(m[1]*V[i]-foot)*k; N[i]=(nb*N[i]).normalized(); var top=Vector3(0,e[3]*.78,0); C.append(Color(clampf(.35+.65*V[i].distance_to(top)/(e[3]*.28),0,1) if V[i].y>e[3]*.5 else .9,0,0))
					var z=[]; z.resize(Mesh.ARRAY_MAX); z[Mesh.ARRAY_VERTEX]=V; z[Mesh.ARRAY_NORMAL]=N; z[Mesh.ARRAY_TEX_UV]=a[Mesh.ARRAY_TEX_UV]; z[Mesh.ARRAY_COLOR]=C; z[Mesh.ARRAY_INDEX]=a[Mesh.ARRAY_INDEX]
					var r=[hashed(z,leaf,s+1),leaf,o.albedo_texture.resource_path]; L[0].append(r); L[1].append(r)
			sc.free()
		var meshes=[]
		for q in 2:
			var me=ArrayMesh.new(); for s in L[q]: me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,s[0])
			ResourceSaver.save(me,"res://baked/trees/%s_%d.res"%[e[0],q],ResourceSaver.FLAG_COMPRESS); meshes.append(me)
		var mesh=meshes[0]; var bb=mesh.get_aabb(); var hw=0.0
		for c in 4: hw=maxf(hw,Vector2(bb.position.x if c&1 else bb.end.x,bb.position.z if c&2 else bb.end.z).length()*0.86)
		var sz=maxf(hw*2.0,bb.end.y)*1.02; var mi=MeshInstance3D.new(); mi.mesh=mesh; vp.add_child(mi); cam.size=sz; cam.near=0.1; cam.far=200.0
		for pas in 2:
			for s in L[0].size():
				var leaf=L[0][s][1]; var sm=ShaderMaterial.new(); var sh=Shader.new()
				sh.code="shader_type spatial; render_mode unshaded,cull_disabled; uniform sampler2D t:source_color,filter_linear_mipmap,repeat_enable; varying vec3 wn; void vertex(){ wn=NORMAL; } void fragment(){ vec4 c=texture(t,UV); %s %s }"%["if(c.a<0.4) discard;" if leaf else "", "ALBEDO=c.rgb*mix(0.35,1.0,COLOR.r);" if pas==0 else "vec3 n=normalize((VIEW_MATRIX*vec4(wn,0.0)).xyz); ALBEDO=pow((n*0.5+0.5),vec3(2.2));"]
				sm.shader=sh; sm.set_shader_parameter("t",load(L[0][s][2])); mi.set_surface_override_material(s,sm)
			var at=Image.create(512*8,512,false,Image.FORMAT_RGBA8)
			for v in 8:
				var a=v*TAU/8.0; var d=Vector3(sin(a),0,cos(a)); cam.position=d*60.0+Vector3(0,sz*0.5,0); cam.rotation=Vector3(0,a,0)
				for k in 4: await process_frame
				var im=vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.fix_alpha_edges(); at.blit_rect(im,Rect2i(0,0,512,512),Vector2i(512*v,0))
			var path="res://baked/trees/%s_%s.png"%[e[0],["col","nrm"][pas]]; at.save_png(path)
			var f=FileAccess.open(path+".import",FileAccess.WRITE)
			f.store_string("[remap]\n\nimporter=\"2d_array_texture\"\ntype=\"CompressedTexture2DArray\"\n\n[deps]\n\nsource_file=\"%s\"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=true\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal=8\nslices/vertical=1\n"%path); f.close()
		mi.free(); info[e[0]]={"size":sz,"height":bb.end.y,"width":hw*2.0,"surf":[L[0].map(func(q): return [q[1],q[2]]),L[1].map(func(q): return [q[1],q[2]])]}
		print(e[0]," size ",snappedf(sz,.01)," high ",snappedf(bb.end.y,.01)," tris ",[mesh.get_faces().size()/3,meshes[1].get_faces().size()/3])
	var f=FileAccess.open("res://baked/trees.json",FileAccess.WRITE); f.store_string(JSON.stringify(info)); f.close(); quit()
