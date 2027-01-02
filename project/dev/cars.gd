extends SceneTree
# Turns a downloaded car (glTF) into what the game needs: nose to +Z, real length in metres, four loose wheels, a paintable body, one
# brake-light surface, fewer triangles and small textures. Writes baked/cars/NAME.scn.
#   godot --headless --path . -s dev/cars.gd -- SOURCE_FOLDER [NAME...]
# rule: [pattern in "node|material", kind, triangles kept]. The first match counts. Kinds: paint, key (paint where the picture is red),
# glass, tail, head, orange, tyre, rubber, rim, wheel (turn with the wheels), chrome, black, badge, keep, drop
# compartments of the light units, in metres: [middle x, y, half width, half height, colour, shape]; shape 0 square, 1 round, 2 headlamp
const RED=Color(.62,.025,.02); const AMBER=Color(.80,.30,.02); const WHITE=Color(.72,.73,.75)
const LENS={
	"ferrari":{"see":.74,"tail":[[.552,.660,.074,.074,RED,1],[.716,.360,.078,.038,RED,0]],"orange":[[.729,.665,.074,.074,AMBER,1],[.711,.433,.066,.036,AMBER,0],[.918,.494,.012,.02,AMBER,0]]},
	"bugatti":{"see":.64,"tail":[[.609,.710,.084,.072,RED,0],[.590,.663,.054,.020,RED,0],[.897,.476,.034,.018,RED,0]],"orange":[[.730,.709,.047,.072,AMBER,0],[.664,.564,.041,.016,AMBER,0],[.867,.438,.017,.017,AMBER,0]]},
	"countach":{"rest":Color(.13,.008,.008),"tail":[[.470,.757,.054,.024,RED,0],[.470,.650,.054,.028,RED,0],[.602,.690,.062,.092,RED,0],[.728,.760,.054,.022,RED,0],[.728,.612,.054,.022,RED,0]],
		"orange":[[.482,.706,.052,.018,WHITE,0],[.728,.686,.056,.045,AMBER,0]],"head":[[.559,.6265,.068,.068,WHITE,2],[.731,.6265,.068,.068,WHITE,2],[.571,.490,.052,.040,WHITE,2],[.688,.490,.052,.040,WHITE,2]]},
	"aston":{"tail":[[.776,.820,.052,.054,AMBER,0],[.661,.849,.057,.025,RED,0],[.661,.792,.057,.025,RED,0],[.546,.849,.052,.025,RED,0],[.546,.792,.052,.025,WHITE,0],[.440,.820,.048,.054,RED,0]],
		"orange":[[.614,.383,.160,.019,AMBER,0]],"head":[[.494,.589,.086,.058,WHITE,2],[.675,.589,.088,.058,WHITE,2]]}}
# number plates: [height of the middle, 1 front or -1 back]
const PLATES={"aston":[[.478,1],[.818,-1]],"countach":[[.69,-1]],"ferrari":[[.655,-1]],"porsche":[[.44,-1]],"bugatti":[[.665,-1]],"corvette":[[.578,-1]]}
const TURN=["tyre","rubber","rim","wheel"]
const CARS={
	"corvette":{"len":4.53,"turn":true,"out":[.46,.27],"rules":[
		["Plane001","badge",0],["Logo.*1372","keep",0],["^(rpm|other)_dial|steeringwheel|Material_1302|Material_1747|Material_1773","drop",0],["dashboard.*Material|dashboard.*#","drop",0],
		["^tire.*(1347|1359)","rubber",0],["^tire","tyre",0],["stock_rim.*(1372|185)","drop",0],["stock_rim.*Acrylic","tyre",0],["stock_rim","rim",5200],
		["Carpaint","paint",0],["tailights","tail",0],["Material_12(51|63)|Material_12(51|63)","head",0],["Material_12(75|87)","orange",0],
		["Glass_Mirror","chrome",0],["Glass","glass",0],["exhaust.*1312","chrome",600],["Leather","keep",0],["1384","black",0],["Material_1239","keep",0],[".","black",0]]},
	"ferrari":{"len":4.43,"turn":false,"out":[.10,.28],"rules":[
		["Cal","drop",0],["Badge","badge",0],["Manufac","drop",0],["_Wheel1A","wheel",16000],["Paint","paint",20000],["red_glass","tail",0],["orange_glass","orange",0],["Window","glass",0],["LightA","head",0],
		["EngineA","keep",3500],["Interior","keep",5000],["Coloured","keep",16000],[".","keep",3000]]},
	"bugatti":{"len":4.40,"turn":false,"out":[.10,.30],"rules":[
		["phong|interior_Badges|in1AG3|int_BG1","drop",0],["\\|badges","badge",0],["\\|plate","drop",0],["\\|wheel","wheel",0],["carpaint","paint",40000],["red_glass","tail",0],["orange_glass","orange",0],["\\|glass","glass",0],["\\|light","head",5000],
		["engine|E0BG2","keep",3000],["\\|(interior|int_color|I0BG2|I1AG)","keep",5000],["coloured","keep",12000],[".","keep",0]]},
	"porsche":{"len":4.26,"turn":false,"out":[.52,.27],"rules":[
		["Sign Rear","orange",0],["Brake|Under_low|Engine|Dash|Decals|Wipers|Seat Clip|Handbrake|Gearbox|Pedals|Adjuster|Fuel_low|Under Hood|Steering|Miroor|Caps|Rear View|Sign","drop",0],
		["^Tire","tyre",0],["^Rim","rim",16000],["Tail Lights","tail",0],["Headlight|Fog","head",0],["Windows|Side Mirror","glass",0],["\\|Base","key",0],[".","keep",5000]]},
	"countach":{"len":4.20,"turn":true,"out":[.28,.28],"rules":[
		["\\|Material.016","tyre",3600],["\\|Material.01[2347]","rim",13000],["CARO","paint",46000],["GLASS","glass",0],["CHROME","chrome",1800],["\\|Material.00[14]$","tail",0],["\\|Material.00[35]$","orange",0],
		["\\|Material.006","glass",0],["\\|Material.0(07|08|09|10)","head",0],["\\|Material.011","chrome",1200],[".","black",7000]]},
	"aston":{"len":4.75,"turn":false,"out":[.48,.25],"rules":[
		["Plane.?013|White","drop",0],["Plane.?011","tail",0],["Punto_GT.001","paint",0],["Punto_GT.00[67]","tyre",0],["Punto_GT.00[45].*Plastic","tyre",0],["\\|Wheel","rim",0],["\\|Body","paint",0],["BlackGlass","glass",0],["\\|material","tail",0],["Orange","orange",0],["\\|Glass","head",0],["Metal","chrome",0],[".","black",0]]}}
func _initialize(): _go()
func _go():
	var a=OS.get_cmdline_user_args(); var src=a[0]
	DirAccess.make_dir_recursive_absolute("res://baked/cars")
	for n in CARS: if a.size()<2 or n in a: bake(n,src+"/"+n+"/scene.gltf",CARS[n])
	quit()
func flat(n:Node,x:Transform3D,out:Array):
	var t=x*(n as Node3D).transform if n is Node3D else x
	if n is MeshInstance3D or n is ImporterMeshInstance3D: out.append([n,t])
	for c in n.get_children(): flat(c,t,out)
func bake(n:String,path:String,R:Dictionary):
	var doc=GLTFDocument.new(); var st=GLTFState.new(); var err=doc.append_from_file(path,st)
	if err!=OK: print("FAILED ",n," ",err); return
	var sc=doc.generate_scene(st); var list=[]; flat(sc,Transform3D(),list)
	var re=[]; for r in R.rules: var q=RegEx.new(); q.compile(r[0]); re.append(q)
	var turn=Basis(Vector3.UP,PI if R.turn else 0.0); var G={} # place:kind:picture -> triangles
	var seen={}; var lo=Vector3.ONE*1e9; var hi=-lo
	for e in list:
		var mesh=e[0].mesh
		if mesh is ImporterMesh: mesh=mesh.get_mesh()
		for s in mesh.get_surface_count():
			var m=mesh.surface_get_material(s) as BaseMaterial3D; var key=String(e[0].name)+"|"+(m.resource_name if m else ""); var ri=0
			while ri<re.size() and re[ri].search(key)==null: ri+=1
			var A=mesh.surface_get_arrays(s); var V=A[Mesh.ARRAY_VERTEX]; var N=A[Mesh.ARRAY_NORMAL]; var U=A[Mesh.ARRAY_TEX_UV]; var I=A[Mesh.ARRAY_INDEX]
			if I==null or I.is_empty(): I=PackedInt32Array(range(V.size()))
			var kind=R.rules[ri][1]; seen[kind+" "+(m.resource_name if m else "")]=int(seen.get(kind+" "+(m.resource_name if m else ""),0))+I.size()/3
			if kind=="drop": continue
			var T=Transform3D(turn)*e[1]; var nb=T.basis.inverse().transposed(); var flip=T.basis.determinant()<0
			var tex=m.albedo_texture if m and kind in ["keep","key","tail","head","wheel","orange","rubber","badge"] else null
			var id=kind+"/"+str(ri)+"/"+(str(tex.get_rid().get_id()) if tex else "c"+m.albedo_color.to_html(false) if kind=="keep" else "-")
			if not G.has(id): G[id]={"kind":kind,"max":R.rules[ri][2],"m":m,"tex":tex,"v":PackedVector3Array(),"n":PackedVector3Array(),"u":PackedVector2Array(),"i":PackedInt32Array()}
			var g=G[id]; var base=g.v.size()
			for i in V.size():
				var p=T*V[i]; g.v.append(p); g.n.append((nb*N[i]).normalized() if N else Vector3.UP); g.u.append(U[i] if U else Vector2.ZERO); lo=lo.min(p); hi=hi.max(p)
			for i in range(0,I.size(),3):
				if flip: g.i.append_array([base+I[i],base+I[i+2],base+I[i+1]])
				else: g.i.append_array([base+I[i],base+I[i+1],base+I[i+2]])
	# size, then the wheels: one per corner, its middle is the middle of everything that turns there
	var k=R.len/(hi.z-lo.z); var mid=(lo+hi)*.5; var box={}
	for g in G.values():
		for i in g.v.size(): g.v[i]=(g.v[i]-Vector3(mid.x,0,mid.z))*k
		if g.kind in TURN:
			for i in g.i: var p=g.v[i]; var c=("F" if p.z>0 else "R")+("L" if p.x>0 else "R"); box[c]=box[c].expand(p) if box.has(c) else AABB(p,Vector3.ZERO)
	for id in G.keys(): # glass low at the front covers the headlights: that stays clear
		var g=G[id]; if g.kind!="glass": continue
		var keep=PackedInt32Array(); var clear=PackedInt32Array()
		for i in range(0,g.i.size(),3):
			var p=(g.v[g.i[i]]+g.v[g.i[i+1]]+g.v[g.i[i+2]])/3.0; var t=[g.i[i],g.i[i+1],g.i[i+2]]
			if p.z>1.25: clear.append_array(t)
			else: keep.append_array(t)
		if clear.size()>0: G[id+"c"]={"kind":"cover","max":0,"m":g.m,"tex":null,"v":g.v,"n":g.n,"u":g.u,"i":clear}; g.i=keep; g.v=g.v.duplicate()
	var floor_y=1e9; for b in box.values(): floor_y=minf(floor_y,b.position.y)
	var hub={}; for c in box: hub[c]=box[c].get_center()-Vector3(0,floor_y,0)
	var root=Node3D.new(); root.name="Car"; var total=0; var heads=AABB(); var hs=false
	var parts={"Body":[]}; for c in hub: parts["Wheel_"+c]=[]
	for g in G.values():
		for i in g.v.size(): g.v[i].y-=floor_y
		if g.kind=="head" and hs==false or g.kind=="head":
			for p in g.v: if p.x>0 and p.z>1.0: heads=heads.expand(p) if hs else AABB(p,Vector3.ZERO); hs=true
		if g.kind in TURN:
			for c in hub:
				var ix=PackedInt32Array()
				for i in range(0,g.i.size(),3):
					var p=(g.v[g.i[i]]+g.v[g.i[i+1]]+g.v[g.i[i+2]])/3.0
					if c==("F" if p.z>0 else "R")+("L" if p.x>0 else "R"): ix.append_array([g.i[i],g.i[i+1],g.i[i+2]])
				if ix.size()>0: parts["Wheel_"+c].append([g,ix,hub[c],int(g.max/4.0)])
		elif g.i.is_empty(): continue
		else: parts.Body.append([g,g.i,Vector3.ZERO,g.max])
	if n=="aston": grille(parts.Body,G)
	for c in hub: parts["Wheel_"+c].append([disc(box[c].size.y*.5,1.0 if c.ends_with("L") else -1.0),null,Vector3.ZERO,0])
	var plates=[]
	for q in PLATES.get(n,[]):
		var far=-1e9; var top=-1e9; var low=-1e9
		for x in [-.22,-.11,0.0,.11,.22]:
			for y in [-.045,0.0,.045]:
				var z=hit(parts.Body,x,q[0]+y,q[1]); far=maxf(far,z)
				if y>0: top=maxf(top,z)
				if y<0: low=maxf(low,z)
		if far>-1e8 and low>-1e8 and top>-1e8: plates.append([Vector3(0,q[0],q[1]*((top+low)*.5+maxf(0.0,far-maxf(top,low))+.012)),q[1],clampf(atan2(low-top,.09),-.45,.28)])
	root.set_meta("plates",plates)
	var mats={}
	for pn in parts:
		var im=ImporterMesh.new(); var count=0
		for q in parts[pn]:
			var g=q[0]; var arr=g.ready if g.has("ready") else pack(g,q[1],q[2],q[3]); count+=arr[Mesh.ARRAY_INDEX].size()/3
			if not mats.has(g): mats[g]=material(g,n)
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES,arr,[],{},mats[g],mats[g].resource_name)
		im.generate_lods(60,-1,[])
		var mi=MeshInstance3D.new(); mi.name=pn; mi.mesh=im.get_mesh(); mi.position=hub[pn.substr(6)] if pn!="Body" else Vector3.ZERO; root.add_child(mi); mi.owner=root; total+=count
	var hc=heads.get_center()
	root.set_meta("front",(hub.FL.z+hub.FR.z)*.5); root.set_meta("rear",-(hub.RL.z+hub.RR.z)*.5); root.set_meta("radius",(box.FL.size.y+box.FR.size.y)*.25); root.set_meta("radius_rear",(box.RL.size.y+box.RR.size.y)*.25)
	root.set_meta("length",R.len); root.set_meta("width",(hi.x-lo.x)*k); root.set_meta("lamp",Vector3(hc.x,hc.y,heads.end.z+.06)); root.set_meta("exhaust",Vector3(R.out[0],R.out[1],-R.len*.5+.06))
	var ps=PackedScene.new(); ps.pack(root); print(n," save ",ResourceSaver.save(ps,"res://baked/cars/%s.scn"%n,ResourceSaver.FLAG_COMPRESS)," triangles ",total," surfaces ",parts.Body.size()," height ",(hi.y-lo.y)*k)
	for m in root.get_meta_list(): print("   ",m," ",root.get_meta(m))
	for c in hub: print("   ",c," ",hub[c]," ",box[c].size)
	var ks=seen.keys(); ks.sort(); var line="   "; for s in ks: line+=s.right(34)+" "+str(seen[s])+"; "
	print(line); root.free(); sc.free()
func pack(g,ix:PackedInt32Array,off:Vector3,most:int)->Array: # only the corners in use, and at most so many triangles
	var a=tidy(g.v,g.n,g.u,ix,off)
	if most>0 and ix.size()/3>most:
		var t=ImporterMesh.new(); t.add_surface(Mesh.PRIMITIVE_TRIANGLES,a); t.generate_lods(60,-1,[])
		var best=-1
		for l in t.get_surface_lod_count(0): if best<0 or t.get_surface_lod_indices(0,l).size()/3>=most*.72: best=l
		if best>=0: a=tidy(a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_NORMAL],a[Mesh.ARRAY_TEX_UV],t.get_surface_lod_indices(0,best),Vector3.ZERO)
	if relief(g):
		var st=SurfaceTool.new(); st.create_from_arrays(a); st.generate_tangents(); a=st.commit_to_arrays()
	return a
func tidy(V,N,U,ix:PackedInt32Array,off:Vector3)->Array:
	var map={}; var v=PackedVector3Array(); var n=PackedVector3Array(); var u=PackedVector2Array(); var o=PackedInt32Array()
	for i in ix:
		if not map.has(i): map[i]=v.size(); v.append(V[i]-off); n.append(N[i]); u.append(U[i])
		o.append(map[i])
	var A=[]; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX]=v; A[Mesh.ARRAY_NORMAL]=n; A[Mesh.ARRAY_TEX_UV]=u; A[Mesh.ARRAY_INDEX]=o
	return A
func relief(g)->bool: return g.kind in ["keep","wheel","rubber","tyre"] and g.m!=null and g.m.normal_texture!=null and not g.has("ready")
func hit(body,x:float,y:float,way:float)->float: # how far the bodywork reaches at this place, to the front or the back
	var best=-1e9
	for q in body:
		if q[0].has("ready"): continue
		var V=q[0].v; var I=q[1]
		for i in range(0,I.size(),3):
			var a=V[I[i]]; var b=V[I[i+1]]; var c=V[I[i+2]]
			if a.z*way<1.2 or minf(a.x,minf(b.x,c.x))>x or maxf(a.x,maxf(b.x,c.x))<x or minf(a.y,minf(b.y,c.y))>y or maxf(a.y,maxf(b.y,c.y))<y: continue
			var d=(b.y-c.y)*(a.x-c.x)+(c.x-b.x)*(a.y-c.y)
			if absf(d)<1e-10: continue
			var k=((b.y-c.y)*(x-c.x)+(c.x-b.x)*(y-c.y))/d; var l=((c.y-a.y)*(x-c.x)+(a.x-c.x)*(y-c.y))/d
			if k<-.001 or l<-.001 or k+l>1.001: continue
			best=maxf(best,(a.z*k+b.z*l+c.z*(1.0-k-l))*way)
	return best
func disc(radius:float,side:float)->Dictionary: # a brake disc behind the spokes
	var st=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r=[radius*.50,radius*.26]; var x=side*.012
	for i in 28:
		var a=TAU*i/28.0; var b=TAU*(i+1)/28.0; var q=[Vector3(x,cos(a)*r[0],sin(a)*r[0]),Vector3(x,cos(b)*r[0],sin(b)*r[0]),Vector3(x,cos(b)*r[1],sin(b)*r[1]),Vector3(x,cos(a)*r[1],sin(a)*r[1])]
		for k in ([0,2,1,0,3,2] if side>0 else [0,1,2,0,2,3]): st.set_normal(Vector3(side,0,0)); st.set_uv(Vector2.ZERO); st.add_vertex(q[k])
	st.index(); return {"kind":"disc","ready":st.commit_to_arrays(),"tex":null,"m":null}
func grille(body,G): # bright bars that follow the nose
	var st=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bar in [[.655,.007],[.632,.003],[.612,.003],[.592,.003],[.572,.003],[.552,.003],[.528,.007]]:
		for i in 12:
			var x0=-.375+.75*i/12.0; var x1=x0+.75/12.0; var z0=hit(body,x0,bar[0],1); var z1=hit(body,x1,bar[0],1)
			if z0<-1e8 or z1<-1e8: continue
			var h=bar[1]; var o=.016; var q=[Vector3(x0,bar[0]-h,z0+o),Vector3(x1,bar[0]-h,z1+o),Vector3(x1,bar[0]+h,z1+o),Vector3(x0,bar[0]+h,z0+o),Vector3(x0,bar[0]+h,z0-.02),Vector3(x1,bar[0]+h,z1-.02)]
			for k in [0,2,1,0,3,2]: st.set_normal(Vector3(0,.25,.97)); st.set_uv(Vector2.ZERO); st.add_vertex(q[k])
			for k in [3,5,2,3,4,5]: st.set_normal(Vector3.UP); st.set_uv(Vector2.ZERO); st.add_vertex(q[k])
	st.index(); body.append([{"kind":"chrome","ready":st.commit_to_arrays(),"tex":null,"m":null},null,Vector3.ZERO,0])
func small(t:Texture2D,most:int,alpha:bool)->ImageTexture:
	var im:Image=t.get_image(); if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGBA8 if alpha else Image.FORMAT_RGB8); var big=maxi(im.get_width(),im.get_height())
	if big>most: im.resize(maxi(4,im.get_width()*most/big),maxi(4,im.get_height()*most/big),Image.INTERPOLATE_LANCZOS)
	im.generate_mipmaps(); if im.get_width()%4==0 and im.get_height()%4==0: im.compress(Image.COMPRESS_S3TC)
	return ImageTexture.create_from_image(im)
func lens(g,car:String)->ShaderMaterial:
	var L=LENS[car]; var m=ShaderMaterial.new(); m.resource_name=String(g.kind).capitalize(); m.shader=load("res://shaders/lens_clear.gdshader" if L.has("see") else "res://shaders/lens.gdshader")
	var C=[]; var T=[]
	for q in L[g.kind]: var t=q[4].srgb_to_linear(); C.append(Vector4(q[0],q[1],q[2],q[3])); T.append(Vector4(t.r,t.g,t.b,q[5]))
	m.set_shader_parameter("cells",C.size()); while C.size()<8: C.append(Vector4()); T.append(Vector4())
	m.set_shader_parameter("cell",C); m.set_shader_parameter("tint",T); m.set_shader_parameter("see",L.get("see",1.0)); m.set_shader_parameter("on",.7)
	if g.kind=="tail" and L.has("rest"): m.set_shader_parameter("rest",L.rest); m.set_shader_parameter("ribbed",1.0)
	return m
func material(g,car:String)->Material:
	if LENS.get(car,{}).has(g.kind): return lens(g,car)
	var m=StandardMaterial3D.new(); m.resource_name=String(g.kind).capitalize(); m.cull_mode=BaseMaterial3D.CULL_DISABLED if g.kind in ["glass","keep","black","cover"] else BaseMaterial3D.CULL_BACK
	if g.tex: m.albedo_texture=small(g.tex,1024 if g.kind in ["key","head"] else 512,g.kind=="badge")
	if relief(g): m.normal_enabled=true; m.normal_texture=small(g.m.normal_texture,512,false); m.normal_scale=g.m.normal_scale
	match g.kind:
		"glass": m.albedo_color=Color(.02,.03,.03,.86); m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness=.04
		"cover": m.albedo_color=Color(.55,.58,.60,.12); m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness=.03; m.metallic_specular=.8
		"badge": m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.metallic=.5; m.roughness=.3
		"rubber": m.albedo_color=Color(.45,.45,.46); m.roughness=.85
		"disc": m.albedo_color=Color(.33,.33,.34); m.metallic=.8; m.roughness=.38
		"tail": m.albedo_color=Color(.55,.03,.02) if g.tex==null else Color.WHITE; m.roughness=.15
		"head": m.albedo_color=Color(.80,.82,.84) if g.tex==null else Color.WHITE; m.roughness=.10; m.metallic=.35
		"orange": m.albedo_color=Color(.75,.27,.02) if g.tex==null else Color.WHITE; m.roughness=.15
		"tyre": m.albedo_color=Color(.022,.022,.023); m.roughness=.85
		"rim": m.albedo_color=Color(.60,.61,.63); m.metallic=.85; m.roughness=.3
		"wheel": m.albedo_color=Color(.62,.63,.65) if car=="bugatti" else Color(.74,.75,.77); m.metallic=.55; m.roughness=.36
		"chrome": m.albedo_color=Color(.62,.63,.65); m.metallic=.9; m.roughness=.22
		"black": m.albedo_color=Color(.018,.018,.02); m.roughness=.6
		"keep": m.albedo_color=(g.m.albedo_color if g.m else Color.WHITE); m.albedo_color.a=1.0; m.metallic=minf(g.m.metallic,.3) if g.m else 0.0; m.roughness=maxf(g.m.roughness,.45) if g.m else .7
	return m
