class_name World extends Node3D
# Builds one circuit: ground, road, plants, buildings, weather. The circuit's course and the places of things come from the data file.
var T:Track; var B:Dictionary; var noise_tex:Texture2D; var sun:DirectionalLight3D; var env:Environment; var stand_pos:=Vector3.ZERO
var last_eye=Vector3.INF; var last_fwd=Vector3.ZERO; var to_sun:=Vector3.UP; var parts={}; var house_spots=[]; var steel:StandardMaterial3D=galv()
const TX="res://assets/tex/"; const PH="res://assets/ph/"
var t0=0
func build(track:Track,report:=Callable()):
	T=track
	B=Biome.of(T)
	t0=Time.get_ticks_msec()
	var fn=FastNoiseLite.new()
	fn.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency=0.012
	fn.fractal_octaves=5
	var im=fn.get_seamless_image(512,512)
	im.generate_mipmaps()
	noise_tex=ImageTexture.create_from_image(im)
	var skip=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--skip="): skip=a
	var n0=0
	var done=0
	for w in ["sky","houses","clear_bridges","forest","maps","land","road","rail","poles","grass","rocks","plants","signs","roadside","stand","pits","sea","lamps","weather","airship"]:
		if not skip.contains(w) or w=="maps": call(w)
		lap_time(w)
		parts[w]=get_children().slice(n0)
		n0=get_child_count()
		if report.is_valid():
			done+=1
			report.call(done/20.0)
			await get_tree().process_frame
# ---------- sky, sun and haze ----------
func sky():
	env=Environment.new()
	var we=WorldEnvironment.new()
	we.environment=env
	add_child(we)
	var sk=Sky.new()
	var m=ShaderMaterial.new()
	m.shader=load("res://shaders/sky.gdshader")
	m.set_shader_parameter("pano",load("res://assets/sky/%s.hdr"%B.sky))
	var want:Vector3=B.az
	var el=deg_to_rad(B.elev)
	m.set_shader_parameter("turn",Biome.SKIES[B.sky][0]-atan2(want.x,-want.z)/TAU)
	m.set_shader_parameter("gain",B.sky_gain)
	m.set_shader_parameter("tint",B.sky_tint)
	m.set_shader_parameter("haze",B.sky_haze)
	m.set_shader_parameter("haze_col",B.fog_col*B.fog_e)
	sk.sky_material=m
	sk.radiance_size=Sky.RADIANCE_SIZE_256
	sk.process_mode=Sky.PROCESS_MODE_QUALITY
	env.background_mode=Environment.BG_SKY
	env.sky=sk
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=1.0
	env.ambient_light_energy=B.ambient
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_exposure=B.exposure
	env.tonemap_white=8.0
	env.ssao_enabled=false
	env.glow_enabled=true
	env.glow_intensity=0.6 if B.night else 0.35
	env.glow_bloom=0.02
	env.glow_hdr_threshold=1.1 if B.night else 1.6
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_SOFTLIGHT if not B.night else Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_EXPONENTIAL
	env.fog_density=B.fog
	env.fog_aerial_perspective=0.0 if B.night or B.sky_haze>0.5 else 0.7
	env.fog_sky_affect=0.0
	env.fog_light_color=B.fog_col
	env.fog_light_energy=B.fog_e
	env.fog_sun_scatter=0.12 if B.sun_e>1.0 else 0.0
	env.adjustment_enabled=true
	env.adjustment_contrast=B.contrast
	env.adjustment_saturation=B.sat
	sun=DirectionalLight3D.new()
	add_child(sun)
	to_sun=Vector3(want.x*cos(el),sin(el),want.z*cos(el))
	sun.look_at_from_position(to_sun*100,Vector3.ZERO)
	sun.light_color=B.sun
	sun.light_energy=B.sun_e
	sun.light_angular_distance=0.0 # a wider sun scatters dots along every shadow
	sun.shadow_enabled=true
	sun.shadow_opacity=1.0 if B.sun_e>1.0 else 0.55
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=82
	sun.directional_shadow_split_1=0.17
	sun.directional_shadow_blend_splits=true
	sun.shadow_bias=0.04
	sun.shadow_normal_bias=1.2
	sun.directional_shadow_fade_start=0.62
# ---------- the land as pictures for the graphics card ----------
var hmap:Texture2D; var nrmap:Texture2D; var near_tex:Texture2D; var shade_tex:Texture2D; var fields_tex:Texture2D; var fields_im:Image
func maps():
	var gn=T.gn
	var im=Image.create_from_data(gn,gn,false,Image.FORMAT_RF,T.grid.to_byte_array())
	hmap=ImageTexture.create_from_image(im)
	var ni=Image.create_from_data(gn,gn,false,Image.FORMAT_RF,T.grid.to_byte_array())
	ni.bump_map_to_normal_map(1.0/T.gs)
	ni.convert(Image.FORMAT_RGB8)
	nrmap=ImageTexture.create_from_image(ni)
	var spots=[]
	for h in house_spots: spots.append([h[0],h[2].x*.5+.2,h[2].z*.5+.2,h[3]])
	var f=T.frame(55)
	var c=f.p+f.r*float(T.d.standSide)*24.5
	spots.append([c,31.0,5.6,atan2(f.r.x,f.r.z)])
	spots.append_array(Pits.spots(T))
	near_tex=ImageTexture.create_from_image(T.near_map(spots))
	shade_tex=ImageTexture.create_from_image(T.shade_map(crowns,to_sun))
	if fields_im==null: field_picture()
func field_picture():
	fields_im=T.field_map(640) if B.fields else Image.create_from_data(2,2,false,Image.FORMAT_RGBA8,PackedByteArray([128,0,0,255,128,0,0,255,128,0,0,255,128,0,0,255]))
	fields_tex=ImageTexture.create_from_image(fields_im)
func geo(m:ShaderMaterial): # hands these pictures to a material
	m.set_shader_parameter("hmap",hmap)
	m.set_shader_parameter("nrmap",nrmap)
	m.set_shader_parameter("near_map",near_tex)
	m.set_shader_parameter("shade_map",shade_tex)
	m.set_shader_parameter("lbox",Vector4(T.cx-T.ge,T.cz-T.ge,2*T.ge,T.gn))
	m.set_shader_parameter("nbox",Vector3(T.nx0,T.nz0,T.nsize))
	m.set_shader_parameter("fmap",fields_tex)
	m.set_shader_parameter("fbox",Vector3(T.cx-T.ge,T.cz-T.ge,2*T.ge))
	m.set_shader_parameter("noise",noise_tex)
static var made={}
func variant(path:String,defs:String)->Shader: # the same shader with other switches
	var key=path+defs
	if not made.has(key):
		var sh=Shader.new()
		sh.code=(load(path) as Shader).code.replace("//DEFS",defs)
		made[key]=sh
	return made[key]
func ground_mat(terrain:bool)->ShaderMaterial:
	var defs="#define TERRAIN\n" if terrain else ""
	defs+="#define SUNNY %.2f\n"%(1.0 if B.sun_e>1.0 else 0.35)
	var set1={"g1":"leafy_grass_diff","g2":"withered_grass_diff","g3":"rocky_trail_diff","rk":"cliff_side_diff","n1":"leafy_grass_nor","n3":"gravel_floor_02_nor","rn":"cliff_side_nor","gr":"gravel_floor_02_diff"}
	if B.kind=="snow":
		defs+="#define SNOW\n"
		set1.merge({"g1":"snow_02_diff","g2":"snow_05_diff","g3":"forest_ground_04_diff","n1":"snow_02_nor"},true)
	elif B.kind=="sand":
		var red=B.red
		defs+="#define SAND\n#define ROCK vec3(%s)\n"%("1.25,0.72,0.46" if red else "1.20,0.98,0.70")
		if red: set1.merge({"g1":"red_sand_diff","g2":"red_laterite_soil_stones_diff","n1":"red_sand_nor","n3":"red_laterite_soil_stones_nor"},true)
		else: set1.merge({"g1":"sand_01_diff","g2":"gravelly_sand_diff","n1":"sand_01_nor","n3":"gravelly_sand_nor"},true)
	else: defs+="#define FIELDS %s\n#define FLOOR floor_t\nuniform sampler2D floor_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;\n"%("1.0" if B.fields else "0.0")
	var m=ShaderMaterial.new()
	m.shader=variant("res://shaders/ground.gdshader",defs)
	for k in set1: m.set_shader_parameter(k,tex(set1[k]))
	m.set_shader_parameter("floor_t",tex("forest_ground_04_diff"))
	m.set_shader_parameter("tone",B.tone)
	m.set_shader_parameter("wet",B.wet)
	m.set_shader_parameter("sea",T.d.seaY if B.coast else -1000.0)
	geo(m)
	return m
const CHUNK=40; const FAR_LAND=760.0
func land_mesh(st:int)->ArrayMesh: # a flat square of 200 m; the shader lifts every corner to its height
	var n=CHUNK/st+1
	var v=PackedVector3Array()
	var idx=PackedInt32Array()
	for j in range(-1,n+1):
		for i in range(-1,n+1): # one extra ring hangs down as a skirt
			var skirt=i<0 or j<0 or i>=n or j>=n
			v.append(Vector3(clampi(i,0,n-1)*st*T.gs,-8.0 if skirt else 0.0,clampi(j,0,n-1)*st*T.gs))
	var w=n+2
	for j in w-1:
		for i in w-1:
			var a=j*w+i
			idx.append_array([a,a+1,a+w,a+1,a+w+1,a+w])
	var nn=PackedVector3Array()
	nn.resize(v.size())
	nn.fill(Vector3.UP)
	var am=ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrs(v,nn,null,null,idx))
	return am
func land():
	var m=ground_mat(true)
	m.set_shader_parameter("step_m",T.gs)
	var fine=land_mesh(1)
	var coarse=land_mesh(2)
	var x0=T.cx-T.ge
	var z0=T.cz-T.ge
	for ci in 256:
		var bx0=(ci%16)*CHUNK
		var bz0=(ci/16)*CHUNK
		var lo=1e9
		var hi=-1e9
		for j in range(bz0,bz0+CHUNK+1,2):
			for i in range(bx0,bx0+CHUNK+1,2):
				var h=T.grid[mini(j,T.gn-1)*T.gn+mini(i,T.gn-1)]
				lo=minf(lo,h)
				hi=maxf(hi,h)
		for q in 2:
			var mi=MeshInstance3D.new()
			mi.mesh=[fine,coarse][q]
			mi.material_override=m
			mi.position=Vector3(x0+bx0*T.gs,0,z0+bz0*T.gs)
			mi.custom_aabb=AABB(Vector3(0,lo-12,0),Vector3(CHUNK*T.gs,hi-lo+20,CHUNK*T.gs))
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if q==0: mi.visibility_range_end=FAR_LAND
			else: mi.visibility_range_begin=FAR_LAND
			add_child(mi)
	strip()
# the strip beside the road, finely modelled, meets the land on both sides
func strip():
	var gmat=ground_mat(false)
	var offs=[7.0,7.6,8.3,9.0,10.0,11.0,12.0,13.0,14.0,15.0,16.0,17.2,18.6,20.0,21.5,23.0,24.5,27.5]
	var jobs=[]
	for side in [-1.0,1.0]:
		for c in range(0,T.N,48): jobs.append([side,c])
	var res=[]
	res.resize(jobs.size())
	var job=func(q0:int):
		var side:float=jobs[q0][0]
		var c:int=jobs[q0][1]
		var v=PackedVector3Array()
		var col=PackedColorArray()
		var idx=PackedInt32Array()
		var n=PackedVector3Array()
		var cnt=mini(48,T.N-c)+1
		var M=offs.size()
		for q in cnt:
			var i=(c+q)%T.N
			var R=Vector3(T.rx[i],0,T.rz[i])*side
			var P=Vector3(T.px[i],0,T.pz[i])
			for o in offs:
				var y=T.side_y(i,o*side)
				var p=P+R*o
				if o>16.0 and T.near(p.x,p.z)<o-1.5: y-=1.2 # another part of the circuit owns this ground
				elif o>24.6: y-=0.25
				elif o>=21.0: y+=0.03
				v.append(Vector3(p.x,y,p.z))
				col.append(Color(1.0-Track.sm(17,26,o),1.0-Track.sm(7.6,9.4,o) if o>7.0 else 1.0,0))
				var sl=(T.side_y(i,(o+0.4)*side)-T.side_y(i,maxf(o-0.4,7.0)*side))/0.8
				n.append((Vector3.UP-R*sl-Vector3(T.tx[i],0,T.tz[i])*T.ty[i]).normalized())
		for q in cnt-1:
			for m in M-1:
				var a=q*M+m
				if side>0: idx.append_array([a,a+M,a+1,a+1,a+M,a+M+1])
				else: idx.append_array([a,a+1,a+M,a+1,a+M+1,a+M])
		res[q0]=arrs(v,n,null,col,idx)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(job,jobs.size()))
	for a in res: add_mesh(a,gmat,false)
func road():
	var m=ShaderMaterial.new()
	m.shader=load("res://shaders/road.gdshader")
	for p in [["a1","clean_asphalt_diff"],["a2","asphalt_04_diff"],["an","asphalt_04_nor"],["ar","asphalt_04_rough"],["dirt",{"snow":"snow_02_diff","sand":"red_sand_diff" if B.red else "sand_01_diff"}.get(B.kind,"gravel_floor_02_diff")]]: m.set_shader_parameter(p[0],tex(p[1]))
	m.set_shader_parameter("noise",noise_tex)
	m.set_shader_parameter("wet",B.wet)
	m.set_shader_parameter("cover",{"snow":1.0,"sand":0.6}.get(B.kind,0.0))
	m.set_shader_parameter("rain",1.0 if B.weather=="rain" else 0.0)
	const X=[-7.05,-4.7,-2.3,0.0,2.3,4.7,7.05]
	for c in range(0,T.N,48):
		var v=PackedVector3Array()
		var n=PackedVector3Array()
		var u=PackedVector2Array()
		var tg=PackedFloat32Array()
		var idx=PackedInt32Array()
		var cnt=mini(48,T.N-c)+1
		for q in cnt:
			var i=(c+q)%T.N
			var up=Vector3(-T.tx[i]*T.ty[i],1,-T.tz[i]*T.ty[i]).normalized()
			for x in X:
				v.append(Vector3(T.px[i]+T.rx[i]*x,T.py[i]+0.02-0.0006*x*x,T.pz[i]+T.rz[i]*x))
				n.append(up)
				u.append(Vector2(x,(c+q)*T.step))
				tg.append_array([T.rx[i],0,T.rz[i],1])
		for q in cnt-1:
			for k in 6:
				var a=q*7+k
				idx.append_array([a,a+7,a+1,a+1,a+7,a+8])
		var A=arrs(v,n,u,null,idx)
		A[Mesh.ARRAY_TANGENT]=tg
		add_mesh(A,m,false)
	# start line
	var f=T.frame(0)
	var st=MeshInstance3D.new()
	var pm=PlaneMesh.new()
	pm.size=Vector2(14,2.4)
	st.mesh=pm
	var im=Image.create(28,4,false,Image.FORMAT_RGB8)
	for y in 4: for x in 28: im.set_pixel(x,y,Color(.82,.82,.8) if (x+y)%2 else Color(.05,.05,.05))
	var sm=plain(Color.WHITE,0.0,0.7-0.4*B.wet)
	sm.albedo_texture=ImageTexture.create_from_image(im)
	sm.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	st.material_override=sm
	st.basis=Basis(Vector3.UP,atan2(f.t.x,f.t.z))
	st.position=f.p+Vector3(0,0.035,0)
	st.cast_shadow=0
	add_child(st)
# ---------- forest: close trees are the scans, the middle distance a lighter version, far ones photographs of the same trees ----------
const NEAR=26.0; const MID=52.0; const SOFT=28.0
var wide:=0.0
var kinds=[] # one per kind of tree: places, live lists
var crowns=[] # x, crown radius, z of every tree, for the shade map
func forest():
	var info=JSON.parse_string(FileAccess.get_file_as_string("res://baked/trees.json"))
	var r=rng(77)
	var lists={}
	field_picture()
	var put=func(kind,x,y,z,s,rot):
		var li:Array=B.trees.get(kind,B.trees.broadleaf)
		var o=li[r.randi()%li.size()]
		var key="%s%s"%[o[0],"*" if kind=="blossom" and B.blossom and not String(o[0]).contains("palm") else ""]
		if not lists.has(key): lists[key]=[]
		var sc=o[1]*s
		var t=r.randf()
		var Q=Basis(Vector3.UP,rot).scaled(Vector3(sc,sc*r.randf_range(0.90,1.12),sc))
		lists[key].append([Transform3D(Q,Vector3(x,y,z)),Color(0.42+0.16*t,0.44+0.11*r.randf(),0.38+0.14*t,0)])
		crowns.append(Vector3(x,maxf(1.0,minf(info[o[0]].width*0.36,info[o[0]].height*0.4)*sc),z))
	for t in T.d.trees:
		var p=Vector3(t[1],0,t[3])
		if blocked(p,1.0): continue
		put.call(t[0],p.x,minf(t[2],T.land(p.x,p.z)-0.1),p.z,clampf(t[4]*0.95,0.7,1.45),t[5])
	# woods on the surrounding hills, and copses between the fields; never where the existing game keeps the view open
	var fn=FastNoiseLite.new()
	fn.seed=9
	fn.frequency=0.0032
	fn.fractal_octaves=4
	var total=0.0
	for k in B.wild: total+=B.wild[k]
	var n=0
	var tries=0
	while n<B.woods and tries<B.woods*7:
		tries+=1
		var x=T.cx+r.randf_range(-1560,1560)
		var z=T.cz+r.randf_range(-1560,1560)
		var rc=Vector2(x-T.cx,z-T.cz).length()
		if rc>1560: continue
		var inside=rc<T.size*0.5+60
		if T.near(x,z)<44.0: continue # everywhere: long circuits reach outside the circle
		var y=T.land(x,z)
		if B.coast and y<T.d.seaY+3.0: continue
		var sl=Vector2(T.land(x+5,z)-y,T.land(x,z+5)-y).length()/5.0
		if sl>0.95: continue
		var w=fn.get_noise_2d(x,z)+0.24*smoothstep(420,800,rc)+0.1*sl
		if inside: w-=0.17
		if B.desert: w=fn.get_noise_2d(x*2.5,z*2.5)+0.06
		if w<-0.03+r.randf()*0.07: continue
		var pick=r.randf()*total
		var kind=""
		for k in B.wild:
			kind=k
			pick-=B.wild[k]
			if pick<=0.0: break
		if B.wild.has("conifer") and B.wild.has("broadleaf"): kind="conifer" if r.randf()<smoothstep(10,130,y)*0.6+B.wild.conifer*0.7 else "broadleaf"
		put.call(kind,x,y-0.2,z,r.randf_range(0.85,1.5),r.randf()*TAU)
		n+=1
	# hedges with single trees along the edges of the fields
	var hn=0
	if B.hedges:
		var S=fields_im.get_width()
		tries=0
		while hn<7000 and tries<400000:
			tries+=1
			var x=T.cx+r.randf_range(-900,900)
			var z=T.cz+r.randf_range(-900,900)
			var c=fields_im.get_pixel(clampi(int((x-T.cx+T.ge)/(2*T.ge)*S),0,S-1),clampi(int((z-T.cz+T.ge)/(2*T.ge)*S),0,S-1))
			if c.a>0.085 or T.near(x,z)<27.0: continue
			var y=T.land(x,z)
			if B.coast and y<T.d.seaY+3.0: continue
			if blocked(Vector3(x,0,z),2.0): continue
			if r.randf()<0.07: put.call("broadleaf",x,y-0.2,z,r.randf_range(0.7,1.1),r.randf()*TAU)
			else: put.call("bush",x,y-0.25,z,r.randf_range(0.9,1.5),r.randf()*TAU)
			hn+=1
	print("  trees ",crowns.size()," of which in hedges ",hn)
	var im_sh=load("res://shaders/impostor.gdshader")
	var lf=load("res://shaders/leaf.gdshader")
	var quad=QuadMesh.new()
	quad.size=Vector2(1,1)
	quad.center_offset=Vector3(0,0.5,0)
	var box=AABB(Vector3(T.cx-1600,-60,T.cz-1600),Vector3(3200,660,3200))
	for key in lists:
		var id=String(key).trim_suffix("*")
		var bl=key.ends_with("*")
		var li=lists[key]
		var I=info[id]
		var palm=id in ["datepalm","coconut","arabpalm","banana"]
		var tall=float(I.height)*li[0][0].basis.y.length()
		var K={"p":PackedVector3Array(),"x":li,"mm":[],"seats":[],"taken":[],"grid":{}}
		# small bushes change to photographs much closer by than tall trees
		var kn=NEAR if tall>7.0 else 22.0
		var km=MID if tall>7.0 else 44.0
		K.near=kn
		K.mid=km
		for e in li: K.p.append(e[0].origin)
		for i in li.size(): # tree numbers per 40 m square, so only nearby squares are looked at while driving
			var sq=Vector2i(floori(K.p[i].x/40.0),floori(K.p[i].z/40.0))
			if not K.grid.has(sq): K.grid[sq]=[]
			K.grid[sq].append(i)
		var im=ShaderMaterial.new()
		im.shader=im_sh
		im.set_shader_parameter("col",load("res://baked/trees/%s_col.png"%id))
		im.set_shader_parameter("nrm",load("res://baked/trees/%s_nrm.png"%id))
		im.set_shader_parameter("size",Vector2(I.size,I.size))
		im.set_shader_parameter("d_in",km)
		im.set_shader_parameter("sun",to_sun)
		im.set_shader_parameter("shape",Vector2(I.width*.5/I.size,I.height/I.size))
		im.set_shader_parameter("band",SOFT*0.6)
		im.set_shader_parameter("snow",0.9 if B.snow else 0.0)
		im.set_shader_parameter("noise",noise_tex)
		im.set_shader_parameter("tint",B.autumn.get(id,B.leaf))
		im.set_shader_parameter("gain",(1.4 if palm else 1.6) if not B.snow else 1.25)
		if bl: im.set_shader_parameter("bloom",Color(1.0,.86,.89,.80))
		K.im=im
		# far pictures in blocks of 400 m, so what is out of view costs nothing
		var blocks={}
		for e in li:
			var sq=Vector2i(floori(e[0].origin.x/400.0),floori(e[0].origin.z/400.0))
			if not blocks.has(sq): blocks[sq]=[]
			blocks[sq].append(e)
		for sq in blocks:
			var lo=1e9
			var hi=-1e9
			for e in blocks[sq]:
				lo=minf(lo,e[0].origin.y)
				hi=maxf(hi,e[0].origin.y)
			var mi=cloud(quad,im,blocks[sq])
			mi.custom_aabb=AABB(Vector3(sq.x*400.0-14,lo-3,sq.y*400.0-14),Vector3(428,hi-lo+40,428))
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for lod in 2:
			var me:ArrayMesh=load("res://baked/trees/%s_%d.res"%[id,lod]).duplicate()
			for s in me.get_surface_count():
				var leaf:bool=I.surf[lod][s][0]
				var m=ShaderMaterial.new()
				m.shader=lf
				m.set_shader_parameter("tex",load(I.surf[lod][s][1]))
				m.set_shader_parameter("leafy",1.0 if leaf else 0.0)
				m.set_shader_parameter("height",I.height)
				m.set_shader_parameter("wind",(0.11 if B.weather in ["wind","sand"] else 0.05)*I.height/6.0)
				m.set_shader_parameter("noise",noise_tex)
				m.set_shader_parameter("d_in",-1.0 if lod==0 else kn)
				m.set_shader_parameter("d_out",kn if lod==0 else km)
				m.set_shader_parameter("band",14.0 if lod==0 else SOFT)
				m.set_shader_parameter("snow",0.9 if B.snow else 0.0)
				m.set_shader_parameter("gain",(1.75 if id.begins_with("fir") else 1.3) if leaf else 1.0)
				m.set_shader_parameter("tint",B.autumn.get(id,B.leaf))
				if lod==1: m.set_shader_parameter("cut",0.33)
				if bl and leaf: m.set_shader_parameter("bloom",Color(1.0,.86,.89,.80))
				me.surface_set_material(s,m)
			var mm=live(me,mini(li.size(),160 if lod==0 else 900),box,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			K.mm.append(mm)
			if lod==1:
				var sme=me.duplicate()
				for s in sme.get_surface_count():
					var q=sme.surface_get_material(s).duplicate()
					q.set_shader_parameter("d_in",-1.0)
					q.set_shader_parameter("d_out",1e6)
					sme.surface_set_material(s,q)
				K.mm.append(live(sme,mini(li.size(),420),box,GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY))
		kinds.append(K)
func blocked(p:Vector3,room:float)->bool: # true where a building stands
	for h in house_spots:
		if Vector2(h[0].x-p.x,h[0].z-p.z).length()<h[1]+room: return true
	return false
func live(mesh:Mesh,count:int,box:AABB,shadow)->MultiMesh: # a list that is refilled while driving
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=count
	mm.visible_instance_count=0
	var node=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.cast_shadow=shadow
	node.custom_aabb=box
	add_child(node)
	return mm
func cloud(mesh:Mesh,mat,li:Array)->MultiMeshInstance3D: # a fixed list of [transform, colour]
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=li.size()
	mm.buffer=packed(li)
	var mi=MultiMeshInstance3D.new()
	mi.multimesh=mm
	if mat!=null: mi.material_override=mat
	add_child(mi)
	return mi
func packed(li:Array)->PackedFloat32Array: # [transform, colour] pairs in the layout MultiMesh.buffer wants
	var b=PackedFloat32Array()
	b.resize(li.size()*16)
	var o=0
	for e in li:
		var x:Transform3D=e[0]
		var c:Color=e[1]
		b[o]=x.basis.x.x; b[o+1]=x.basis.y.x; b[o+2]=x.basis.z.x; b[o+3]=x.origin.x
		b[o+4]=x.basis.x.y; b[o+5]=x.basis.y.y; b[o+6]=x.basis.z.y; b[o+7]=x.origin.y
		b[o+8]=x.basis.x.z; b[o+9]=x.basis.y.z; b[o+10]=x.basis.z.z; b[o+11]=x.origin.z
		b[o+12]=c.r; b[o+13]=c.g; b[o+14]=c.b; b[o+15]=c.a
		o+=16
	return b
var eyes=[] # [place, direction, opening angle, width : height] of every camera in use
var last_eye2=Vector3.INF
var last_fwd2=Vector3.ZERO
var weather_node2:MeshInstance3D
func double_weather(on:bool): # rain around both cameras, each seen by one of them only
	if weather_node==null: return
	if on and weather_node2==null:
		weather_node2=weather_node.duplicate()
		add_child(weather_node2)
	weather_node.layers=1<<10 if on else 1
	if weather_node2:
		weather_node2.layers=1<<11
		weather_node2.visible=on
func follow(eye:Vector3,fwd:Vector3): # one camera
	var shape=get_viewport().get_visible_rect().size
	watch([[eye,fwd,get_viewport().get_camera_3d().fov,shape.x/shape.y]])
func watch(E:Array):
	eyes=E
	var eye:Vector3=E[0][0]
	var fwd:Vector3=E[0][1]
	var two=E.size()>1
	var eye_b:Vector3=E[1][0] if two else eye
	var fwd_b:Vector3=E[1][1] if two else fwd
	RenderingServer.global_shader_parameter_set("eye",eye)
	RenderingServer.global_shader_parameter_set("eye2",eye_b)
	if weather_node: weather_node.position=eye
	if two and weather_node2: weather_node2.position=eye_b
	if two and turf2.is_empty():
		var keep=turf
		turf=[]
		grass()
		turf2=turf
		turf=keep
		thin_grass(thinned)
	move_grass(turf,eye,Vector3.INF)
	if two: move_grass(turf2,eye_b,eye)
	elif not turf2.is_empty():
		for t in turf2:
			for n in t.nodes:
				n.queue_free()
		turf2=[]
	if eye.distance_to(last_eye)<2.5 and fwd.dot(last_fwd)>0.9995 and eye_b.distance_to(last_eye2)<2.5 and fwd_b.dot(last_fwd2)>0.9995: return
	last_eye=eye
	last_fwd=fwd
	last_eye2=eye_b
	last_fwd2=fwd_b
	for K in kinds:
		var want=[{},{},{}]
		for e in E: trees_for(K,e,want)
		for q in 3: seat(K,q,want[q])
func trees_for(K,e:Array,want:Array):
	var eye:Vector3=e[0]
	var fwd:Vector3=e[1]
	# trees that cannot be in the picture (behind or far to the side) are left out, with 13 m and 9 degrees to spare
	var half=minf(1.5,atan(e[3]*tan(deg_to_rad(e[2]*0.5)))+0.16+wide)
	var flat=Vector3(fwd.x,0,fwd.z).normalized()
	var edge_l=flat.rotated(Vector3.UP,half-PI*0.5)
	var edge_r=flat.rotated(Vector3.UP,PI*0.5-half)
	var reach=90.0
	var P=K.p
	var r_near=(K.near+17.0)*(K.near+17.0)
	var r_mid=(K.mid+SOFT+3.0)*(K.mid+SOFT+3.0)
	for sx in range(floori((eye.x-reach)/40.0),floori((eye.x+reach)/40.0)+1):
		for sz in range(floori((eye.z-reach)/40.0),floori((eye.z+reach)/40.0)+1):
			var sq=Vector2i(sx,sz)
			if not K.grid.has(sq): continue
			for i in K.grid[sq]:
				var off=P[i]-eye
				var d=off.length_squared()
				if d>reach*reach: continue
				if off.dot(fwd)>-25.0: want[2][i]=true
				if off.dot(edge_l)<-13.0 or off.dot(edge_r)<-13.0: continue
				if d<r_near: want[0][i]=true
				if d>100.0 and d<r_mid: want[1][i]=true
const GONE=Transform3D(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3(0,-500,0))
func seat(K,q:int,want:Dictionary): # every tree keeps its own place in the list while it is there
	var mm:MultiMesh=K.mm[q]
	if K.seats.size()<=q:
		var u=PackedByteArray()
		u.resize(mm.instance_count)
		K.seats.append({})
		K.taken.append(u)
	var seats:Dictionary=K.seats[q]
	var taken:PackedByteArray=K.taken[q]
	for i in seats.keys():
		if want.has(i): continue
		mm.set_instance_transform(seats[i],GONE)
		taken[seats[i]]=0
		seats.erase(i)
	for i in want:
		if seats.has(i): continue
		var s=taken.find(0)
		if s<0: break
		taken[s]=1
		seats[i]=s
		mm.set_instance_transform(s,K.x[i][0])
		mm.set_instance_custom_data(s,K.x[i][1])
	K.taken[q]=taken
	mm.visible_instance_count=taken.rfind(1)+1
# ---------- grass that travels with the camera ----------
var turf=[] # layers: cell size, cells per side, nodes, lists per distance, where each node is
func grass():
	if B.grass<=0.0: return
	var g=(load(PH+"grass_bermuda_01/grass_bermuda_01.gltf") as PackedScene).instantiate()
	var small=[]
	for m in g.find_children("*","MeshInstance3D",true,false):
		if (m.name.contains("medium") or m.name.contains("small") or m.name.contains("single")) and m.mesh.surface_get_array_index_len(0)<=54: small.append(m.mesh)
	var g2=(load(PH+"grass_medium_02/grass_medium_02.gltf") as PackedScene).instantiate()
	var tuft=[]
	for m in g2.find_children("*","MeshInstance3D",true,false): tuft.append(m.mesh)
	var r=rng(5)
	var patch=func(src,count,size,smin,smax):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in count:
			var s=r.randf_range(smin,smax)
			st.append_from(src[r.randi()%src.size()],0,Transform3D(Basis(Vector3.UP,r.randf()*TAU).rotated(Vector3(1,0,0),r.randf_range(-.25,.25)).scaled(Vector3(s*1.25,s,s*1.25)),Vector3(r.randf_range(-size,size)*.5,-0.01,r.randf_range(-size,size)*.5)))
		st.index()
		return st.commit()
	var sh=load("res://shaders/grass.gdshader")
	var G=B.grass_col*Vector3(0.94,0.96,0.72)*(B.tone if B.kind=="green" else Vector3.ONE)
	# picture, mesh, cell, clumps per square metre, reach, height
	var dry:bool=B.kind!="green"
	var L=[["grass_bermuda_01",patch.call(small,21,0.8,1.3,2.2),8.0,2.3,28.0,1.0],["grass_bermuda_01",patch.call(small,20,1.6,2.1,3.5),25.0,0.62,104.0,1.0],["grass_medium_02",tuft[0],25.0,0.10,62.0,1.2]]
	if dry: L=[["grass_medium_02",tuft[0],20.0,0.55,90.0,1.5],["grass_medium_02",tuft[mini(1,tuft.size()-1)],20.0,0.45,70.0,1.3],["grass_bermuda_01",patch.call(small,9,1.2,1.6,3.0),12.5,0.5,40.0,1.0]]
	for q in L.size():
		var e=L[q]
		var m=ShaderMaterial.new()
		m.shader=sh
		geo(m)
		m.set_shader_parameter("tex",load("res://assets/leaf/%s.png"%e[0]))
		m.set_shader_parameter("reach",e[4])
		m.set_shader_parameter("tone",G)
		m.set_shader_parameter("thick",B.grass*1.7)
		m.set_shader_parameter("verge",e[5])
		m.set_shader_parameter("fields",1.0 if B.fields else 0.0)
		m.set_shader_parameter("snow",1.0 if B.snow else 0.0)
		m.set_shader_parameter("sunny",1.0 if B.sun_e>1.0 else 0.35)
		m.set_shader_parameter("amp",0.09 if B.weather in ["wind","sand"] else 0.05)
		var cell:float=e[2]
		var li=[]
		for i in int(cell*cell*e[3]):
			var t=r.randf()
			var s=r.randf_range(.75,1.25)
			li.append([Transform3D(Basis(Vector3.UP,r.randf()*TAU).scaled(Vector3(s,s,s)),Vector3(r.randf()*cell,0,r.randf()*cell)),Color(.44+.14*t,.46+.1*r.randf(),.4+.1*t,r.randf())])
		li.sort_custom(func(a,b): return a[1].a<b[1].a)
		var mms=[]
		for w in [0.3,0.6,1.0]: # what is far away needs only the part of the list that reaches that far
			var part=li.filter(func(x): return x[1].a<w)
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_custom_data=true
			mm.mesh=e[1]
			mm.instance_count=part.size()
			mm.buffer=packed(part)
			mms.append(mm)
		var side=int(ceil(e[4]/cell))*2+1
		var nodes=[]
		for i in side*side:
			var n=MultiMeshInstance3D.new()
			n.multimesh=mms[2]
			n.material_override=m
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.visible=false
			add_child(n)
			nodes.append(n)
		var at=[]
		at.resize(side*side)
		turf.append({"cell":cell,"side":side,"nodes":nodes,"mm":mms,"at":at,"reach":e[4],"last":Vector3.INF})
	g.free()
	g2.free()
var turf2=[]
var thinned:=1.0
func thin_grass(share:float): # the lists begin with the clumps that reach furthest, so this thins out close by first
	thinned=share
	for t in turf+turf2:
		for m in t.mm: m.visible_instance_count=int(m.instance_count*share)
func move_grass(layers:Array,eye:Vector3,other:Vector3): # other: the first camera, whose grass is already there
	for t in layers:
		if eye.distance_squared_to(t.last)<1.0: continue
		t.last=eye
		var c:float=t.cell
		var n:int=t.side
		var ex=floori(eye.x/c)
		var ez=floori(eye.z/c)
		for j in range(ez-n/2,ez+n/2+1):
			for i in range(ex-n/2,ex+n/2+1):
				var q=posmod(j,n)*n+posmod(i,n)
				var node:MultiMeshInstance3D=t.nodes[q]
				var key=Vector2i(i,j)
				if t.at[q]!=key:
					t.at[q]=key
					var y=T.land((i+.5)*c,(j+.5)*c)
					# each cell shows the same clumps, turned a quarter or more so no pattern shows
					var turn=posmod(i*7+j*13+i*j,4)
					node.transform=Transform3D(Basis(Vector3.UP,turn*PI*.5),Vector3((i+(1 if turn in [2,3] else 0))*c,0,(j+(1 if turn in [1,2] else 0))*c))
					node.custom_aabb=AABB(Vector3(-.6,y-c*.8-3,-.6),Vector3(c+1.2,c*1.6+7,c+1.2))
				var dx=maxf(0.0,maxf(i*c-eye.x,eye.x-(i+1)*c))
				var dz=maxf(0.0,maxf(j*c-eye.z,eye.z-(j+1)*c))
				var d=sqrt(dx*dx+dz*dz)
				node.visible=d<t.reach
				if other!=Vector3.INF and node.visible:
					var ax=maxf(0.0,maxf(i*c-other.x,other.x-(i+1)*c))
					var az=maxf(0.0,maxf(j*c-other.z,other.z-(j+1)*c))
					if ax*ax+az*az<t.reach*t.reach: node.visible=false
				if node.visible: node.multimesh=t.mm[2 if d<t.reach*.47 else (1 if d<t.reach*.73 else 0)]
# ---------- houses: mostly 3D scans of real buildings ----------
# height in metres (0 = as modelled), metres into the soil, side that faces the road, own shader for the photographed ones, brightness, parts to leave out
const HOUSES={
	"farm":[0.0,0.55,0.0,false,1.0,""],
	"cottage":[9.8,0.75,PI/2,false,1.25,""],
	"chapel":[8.6,0.45,0.6,false,1.0,""],
	"barn":[5.8,0.35,0.6,false,0.92,""],
	"thatched":[5.2,0.35,0.5,false,0.95,""],
	"ba987b3d4a1e4b96822048f5cc32c4ec":[0.0,0.05,0.6,true,1.9,""],
	"7cc11da859b94699b2151d68b7700e09":[0.0,0.05,0.6,true,3.2,""],
	"b75d4fbbee614c4898ee5214b9fd04aa":[0.0,0.05,0.6,true,1.9,""],
	"lavenham":[0.0,0.25,0.0,false,1.15,""],
	"troyes8":[13.5,0.3,0.0,false,1.35,""],
	"troyes2":[11.0,0.3,0.0,false,1.35,""],
	"chalet":[9.0,0.6,0.0,false,1.0,""],
	"woodhouse":[6.2,0.25,0.0,false,1.05,""],
	"shed":[3.8,0.2,0.0,false,1.0,""],
	"church":[25.0,0.7,0.6,false,1.25,""],
	"ruin":[4.2,0.25,0.0,false,1.0,"GROUND"],
	"desert1":[4.0,0.2,0.0,false,1.3,""],
	"desert2":[7.6,0.2,PI/2,false,1.15,""],
	"temple":[11.0,0.5,0.0,false,1.15,"Plane"]}
var snow_cap:ShaderMaterial
func snow_layer()->ShaderMaterial: # a coat of snow on everything that faces the sky
	if snow_cap==null:
		snow_cap=ShaderMaterial.new()
		snow_cap.shader=load("res://shaders/snowcap.gdshader")
		snow_cap.set_shader_parameter("noise",noise_tex)
	return snow_cap
func houses():
	var src={}
	var prev=null
	var g=-1
	var kin=0
	var i=0
	for h in T.d.houses:
		var p=Vector3(h.x,h.y,h.z)
		if prev!=null and p.distance_to(prev)<17.5: kin+=1
		else:
			kin=0
			g+=1
		prev=p
		var grp=B.houses[g%B.houses.size()]
		if kin>=grp.size(): continue
		var id:String=grp[kin]
		var H=HOUSES[id]
		if not src.has(id):
			src[id]=(load("res://assets/houses/%s.glb"%id) as PackedScene).instantiate()
			src[id].scene_file_path="" # otherwise a copy brings back the parts removed here
			if H[5]!="":
				for m in src[id].find_children("*","MeshInstance3D",true,false):
					if String(m.name).begins_with(H[5]): m.free()
		# turn the good side towards the nearest piece of road
		var best=1e18
		var to=Vector3.FORWARD
		for q in range(0,T.N,2):
			var d=Vector3(T.px[q]-p.x,0,T.pz[q]-p.z)
			if d.length_squared()<best:
				best=d.length_squared()
				to=d
		var n=src[id].duplicate()
		add_child(n)
		var bb=AABB()
		var first=true
		for m in n.find_children("*","MeshInstance3D",true,false):
			var x=m.transform
			var q=m.get_parent()
			while q!=n:
				x=q.transform*x
				q=q.get_parent()
			var b=x*m.get_aabb()
			bb=b if first else bb.merge(b)
			first=false
			m.lod_bias=1.5
			if B.snow: m.material_overlay=snow_layer()
			for s in m.mesh.get_surface_count():
				var o=m.mesh.surface_get_material(s)
				if not (o is BaseMaterial3D): continue
				if H[3]:
					var c=ShaderMaterial.new()
					c.shader=load("res://shaders/house.gdshader")
					c.set_shader_parameter("tex",o.albedo_texture)
					c.set_shader_parameter("stone_n",tex("plastered_stone_wall_nor"))
					c.set_shader_parameter("noise",noise_tex)
					c.set_shader_parameter("gain",H[4])
					c.set_shader_parameter("bounce",0.16 if B.sun_e>1.0 and not B.night else 0.0)
					m.set_surface_override_material(s,c)
				else: m.set_surface_override_material(s,house_mat(o,H[4],id=="temple"))
		var k=1.0 if H[0]==0.0 else H[0]/bb.size.y
		var size=bb.size*k
		var ang=atan2(to.x,to.z)-H[2]+(kin-1)*0.22
		var Q=Basis(Vector3.UP,ang)
		# never closer to the road than the verge allows
		var away=Vector2(size.x,size.z).length()*0.5+19.0-sqrt(best)
		if away>0.0: p-=to.normalized()*away
		var lo=1e9
		for c in 4:
			var e=p+Q*Vector3(size.x*0.43*(1 if c&1 else -1),0,size.z*0.43*(1 if c&2 else -1))
			lo=minf(lo,T.land(e.x,e.z))
		var ce=bb.get_center()
		n.transform=Transform3D(Q,Vector3(p.x,lo-H[1],p.z))*Transform3D(Basis().scaled(Vector3.ONE*k),Vector3(-ce.x,-bb.position.y,-ce.z)*k)
		if H[3] or id in ["lavenham","troyes8","troyes2","chalet","desert1"]: plinth(p,Q,size,lo)
		if OS.get_cmdline_user_args().has("--fades"): print("  house ",id.left(9)," ",size.snapped(Vector3.ONE*.1))
		house_spots.append([Vector3(p.x,lo,p.z),maxf(size.x,size.z)*0.5,size,ang])
		if B.night: # a light above the door
			var l=OmniLight3D.new()
			l.light_color=Color(1.0,0.72,0.40)
			l.light_energy=2.2
			l.omni_range=13.0
			l.position=Vector3(p.x,lo+2.6,p.z)+to.normalized()*(size.z*0.5+0.9)
			l.distance_fade_enabled=true
			l.distance_fade_begin=170.0
			l.distance_fade_length=50.0
			add_child(l)
		i+=1
	for k in src: src[k].free()
func house_mat(o:BaseMaterial3D,gain:float,stone:bool)->BaseMaterial3D:
	var c=o.duplicate()
	c.metallic=0.0
	c.roughness=0.9
	c.albedo_color=Color(gain,gain,gain)
	if stone or c.albedo_texture==null: # the temple comes without pictures: worn sandstone blocks
		c.albedo_texture=tex("worn_rock_natural_01_diff") if stone else null
		c.albedo_color=Color(1.35,1.02,0.70) if stone else o.albedo_color
		if stone:
			c.normal_enabled=true
			c.normal_texture=tex("worn_rock_natural_01_nor")
			c.uv1_triplanar=true
			c.uv1_world_triplanar=true
			c.uv1_scale=Vector3.ONE*0.22
	c.transparency=0
	if B.sun_e>1.0 and not B.night: # light that the sunny ground throws back on shaded walls
		c.emission_enabled=true
		c.emission_texture=c.albedo_texture
		c.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
		c.emission=Color(1.0,0.95,0.85)
		c.emission_energy_multiplier=(0.16*gain) if c.albedo_texture!=null else 0.02
	c.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
	c.cull_mode=BaseMaterial3D.CULL_DISABLED
	c.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return c
func rocks():
	var ms=[]
	for id in ["stone_01","boulder_01"]:
		var g=(load(PH+"%s/%s.gltf"%[id,id]) as PackedScene).instantiate()
		for m in g.find_children("*","MeshInstance3D",true,false):
			var me:Mesh=m.mesh
			if B.desert:
				me=me.duplicate()
				for s in me.get_surface_count():
					var o=me.surface_get_material(s).duplicate()
					o.albedo_color=Color(1.7,0.92,0.55) if B.red else Color(1.55,1.22,0.85)
					me.surface_set_material(s,o)
			ms.append(me)
		g.free()
	var i=0
	for e in T.d.rocks:
		var o=Vector3(e[12],0,e[14])
		var s=Vector3(e[0],e[1],e[2]).length()
		var me=ms[i%ms.size()]
		var want=clampf(s*1.1,0.5,3.2)
		o.y=T.land(o.x,o.z)-want*0.16
		i+=1
		if T.near(o.x,o.z)<19 or blocked(o,0.5): continue
		var mi=MeshInstance3D.new()
		mi.mesh=me
		mi.transform=Transform3D(Basis(Vector3.UP,i*2.4).scaled(Vector3.ONE*want/me.get_aabb().size.length()*1.7),o)
		mi.visibility_range_end=1100
		if B.snow: mi.material_overlay=snow_layer()
		add_child(mi)
# ---------- shrubs, ferns and flowers along the verges and the edge of the woods ----------
func plants():
	var r=rng(41)
	var lf=load("res://shaders/leaf.gdshader")
	# plant, versions, size from, to, visible to, soft edge, height, share
	var K0=[["shrub_02",["shrub_02_a","shrub_02_b","shrub_02_c","shrub_02_d"],0.75,1.35,105.0,40.0,2.0,0.30],["shrub_03",["shrub_03_a","shrub_03_c"],1.3,2.6,75.0,30.0,1.0,0.35],["fern_02",["fern_02_a","fern_02_d"],1.2,2.4,60.0,25.0,1.0,0.35]]
	var tint=Color(1,1,1)
	var many=1.0
	if B.snow:
		K0=[["shrub_02",["shrub_02_a","shrub_02_c"],0.6,1.0,105.0,40.0,2.0,1.0]]
		tint=Color(0.95,0.78,0.60)
		many=0.35
	elif B.desert:
		K0=[["shrub_02",["shrub_02_a","shrub_02_b","shrub_02_d"],0.45,0.95,105.0,40.0,2.0,0.6],["shrub_03",["shrub_03_a","shrub_03_c"],1.0,2.0,75.0,30.0,1.0,0.4]]
		tint=Color(1.45,1.15,0.72)
		many=0.6
	elif B.country=="Brazil":
		K0[2][2]=2.0
		K0[2][3]=4.2
		K0[2][4]=85.0
		many=1.35
	var spots=[]
	for t in T.d.trees: # most of them in the shade of trees, some loose along the guard rail
		if T.near(t[1],t[3])>55.0: continue
		for q in 2:
			if r.randf()<0.62*many: spots.append([Vector2(t[1],t[3])+Vector2.from_angle(r.randf()*TAU)*r.randf_range(1.2,4.5),r.randf()])
	for q in int(700*many):
		var f=T.frame(r.randf()*T.L)
		var o=f.p+f.r*r.randf_range(16.8,32.0)*(1.0 if r.randf()<0.5 else -1.0)
		spots.append([Vector2(o.x,o.z),r.randf()])
	var lists={}
	var n=0
	for s in spots:
		var x=s[0].x
		var z=s[0].y
		if T.near(x,z)<15.8 or blocked(Vector3(x,0,z),0.5) or near_stand(x,z): continue
		var k=0
		var w=s[1]
		while k<K0.size()-1 and w>K0[k][7]:
			w-=K0[k][7]
			k+=1
		var K=K0[k]
		var key="%d|%d|%d|%d"%[k,r.randi()%K[1].size(),floori(x/45.0),floori(z/45.0)]
		if not lists.has(key): lists[key]=[]
		var sc=r.randf_range(K[2],K[3])
		var j=r.randf()
		lists[key].append([Transform3D(Basis(Vector3.UP,r.randf()*TAU).scaled(Vector3.ONE*sc),Vector3(x,T.land(x,z)-0.04,z)),Color(.42+.14*j,.46+.1*r.randf(),.38+.1*j,1)])
		n+=1
	var meshes={}
	for k in K0.size():
		var K=K0[k]
		var sc=(load(PH+"%s/%s.gltf"%[K[0],K[0]]) as PackedScene).instantiate()
		var m=ShaderMaterial.new()
		m.shader=lf
		m.set_shader_parameter("tex",load("res://assets/leaf/%s.png"%K[0]))
		m.set_shader_parameter("noise",noise_tex)
		m.set_shader_parameter("height",K[6])
		m.set_shader_parameter("wind",0.02)
		m.set_shader_parameter("d_out",K[4]-K[5])
		m.set_shader_parameter("band",K[5])
		m.set_shader_parameter("tint",tint)
		m.set_shader_parameter("snow",0.55 if B.snow else 0.0)
		for v in K[1].size():
			var src=sc.find_child(K[1][v],true,false)
			var A=src.mesh.surface_get_arrays(0)
			var V=A[Mesh.ARRAY_VERTEX]
			var I=A[Mesh.ARRAY_INDEX]
			var top=src.mesh.get_aabb().end.y
			# a random number per leaf cluster, so the plant thins out leaf by leaf
			var id=PackedInt32Array()
			id.resize(V.size())
			for q in V.size(): id[q]=q
			for pas in 3:
				for q in range(0,I.size(),3):
					var lo=mini(id[I[q]],mini(id[I[q+1]],id[I[q+2]]))
					id[I[q]]=lo
					id[I[q+1]]=lo
					id[I[q+2]]=lo
			var col=PackedColorArray()
			for q in V.size(): col.append(Color(clampf(0.35+0.75*V[q].y/top,0.0,1.0),Track.h2(id[q],k+3),0)) # darker towards the ground
			A[Mesh.ARRAY_COLOR]=col
			var am=ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,A)
			am.surface_set_material(0,m)
			meshes["%d|%d"%[k,v]]=am
		sc.free()
	for key in lists:
		var a=key.split("|")
		var mi=cloud(meshes[a[0]+"|"+a[1]],null,lists[key])
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if a[0]=="0" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end=K0[int(a[0])][4]+34.0
	print("  undergrowth ",n," in ",lists.size()," groups")
func pits(): Pits.build(self)
func near_stand(x:float,z:float)->bool:
	if Pits.near(T,x,z): return true
	var f=T.frame(55)
	var q=Vector3(x,0,z)-f.p
	return absf(q.dot(f.t))<33.0 and absf(q.dot(f.r)*float(T.d.standSide)-24.0)<8.5
# ---------- sea ----------
func sea():
	if not B.coast: return
	var mi=MeshInstance3D.new()
	var pm=PlaneMesh.new()
	pm.size=Vector2(9000,9000)
	mi.mesh=pm
	var m=ShaderMaterial.new()
	m.shader=load("res://shaders/sea.gdshader")
	m.set_shader_parameter("noise",noise_tex)
	m.set_shader_parameter("sea",T.d.seaY)
	geo(m)
	mi.material_override=m
	mi.position=Vector3(T.cx,T.d.seaY,T.cz)
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
# ---------- street lamps on the night circuits ----------
func lamps():
	if not B.lamps: return
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tube=func(a:Vector3,b:Vector3,r0:float,r1:float):
		var c=CylinderMesh.new()
		c.height=a.distance_to(b)
		c.bottom_radius=r0
		c.top_radius=r1
		c.radial_segments=10
		c.rings=1
		var y=(b-a).normalized()
		var x=y.cross(Vector3(0,0,1)).normalized()
		st.append_from(c,0,Transform3D(Basis(x,y,x.cross(y)),(a+b)*.5))
	tube.call(Vector3(0,-.6,0),Vector3(0,1.1,0),.15,.15)
	tube.call(Vector3(0,1.0,0),Vector3(0,7.3,0),.11,.065)
	var prev=Vector3(0,7.25,0)
	for q in range(1,9):
		var t=q/8.0
		var e=Vector3(0,7.2,0).lerp(Vector3(.1,8.55,0),t).lerp(Vector3(.1,8.55,0).lerp(Vector3(2.7,8.58,0),t),t)
		tube.call(prev,e,.05,.05)
		prev=e
	var b=BoxMesh.new()
	b.size=Vector3(1.0,.14,.38)
	st.append_from(b,0,Transform3D(Basis(),Vector3(3.1,8.57,0)))
	var post=st.commit()
	var glow=BoxMesh.new()
	glow.size=Vector3(.8,.03,.28)
	var gm=plain(Color(.2,.12,.05))
	gm.emission_enabled=true
	gm.emission=Color(1.0,.62,.28)
	gm.emission_energy_multiplier=14.0
	var xs=[]
	var gs=[]
	var k=0
	var s=12.0
	while s<T.L-12.0:
		var side=1.0 if k%2 else -1.0
		var f=T.frame(s)
		var p=f.p+f.r*side*15.6
		k+=1
		s+=34.0
		if T.near(p.x,p.z)<13.6: continue
		var inw=-f.r*side
		var Q=Basis(inw,Vector3.UP,inw.cross(Vector3.UP))
		xs.append(Transform3D(Q,p+Vector3(0,-.3,0)))
		var h=p+inw*3.1+Vector3(0,8.18,0)
		gs.append(Transform3D(Q,h))
		var l=SpotLight3D.new()
		l.position=h
		l.rotation.x=-PI/2
		l.spot_angle=68.0
		l.spot_angle_attenuation=0.6
		l.spot_range=26.0
		l.spot_attenuation=0.7
		l.light_energy=26.0
		l.light_color=Color(1.0,.70,.38)
		l.light_specular=0.8
		l.distance_fade_enabled=true
		l.distance_fade_begin=210.0
		l.distance_fade_length=60.0
		add_child(l)
	multi(post,steel,xs)
	multi(glow,gm,gs,0.0,null,false)
# ---------- rain, snow, dust ----------
var weather_node:MeshInstance3D
var weather_mat:ShaderMaterial
func airship():
	if String(T.d.get("airship",""))=="": return
	var a=Airship.new()
	add_child(a)
	a.setup(self,T.d.airship)
func weather():
	# number, box, fall per second, colour, opacity, size, streak length
	var P={"rain":[5200,Vector3(46,20,46),Vector3(1.5,-17,1),Color(.78,.84,.90),.30,.011,.05],"snow":[5200,Vector3(44,18,44),Vector3(1.2,-1.9,.8),Color(.97,.98,1.0),.85,.028,0.0],"sand":[3400,Vector3(50,14,50),Vector3(17,-1.0,6),Color(.86,.68,.44) if B.country=="Egypt" else Color(.78,.46,.26),.35,.02,.03],"wind":[900,Vector3(60,14,60),Vector3(13,-.8,4),Color(.97,.98,1.0),.5,.02,.02]}.get(B.weather)
	if P==null: return
	var v=PackedVector3Array()
	var u=PackedVector2Array()
	var idx=PackedInt32Array()
	var r=rng(17)
	for i in P[0]:
		var s=Vector3(r.randf(),r.randf(),r.randf())
		for c in 4:
			v.append(s)
			u.append(Vector2(c&1,c>>1))
		idx.append_array([i*4,i*4+1,i*4+2,i*4+1,i*4+3,i*4+2])
	var A=[]
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX]=v
	A[Mesh.ARRAY_TEX_UV]=u
	A[Mesh.ARRAY_INDEX]=idx
	var am=ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,A)
	weather_mat=ShaderMaterial.new()
	weather_mat.shader=load("res://shaders/falling.gdshader")
	weather_mat.set_shader_parameter("box",P[1])
	weather_mat.set_shader_parameter("fall",P[2])
	weather_mat.set_shader_parameter("col",Vector3(P[3].r,P[3].g,P[3].b)*(0.35 if B.night else 1.0))
	weather_mat.set_shader_parameter("opacity",P[4])
	weather_mat.set_shader_parameter("size",P[5])
	weather_mat.set_shader_parameter("streak",P[6])
	weather_node=MeshInstance3D.new()
	weather_node.mesh=am
	weather_node.material_override=weather_mat
	weather_node.custom_aabb=AABB(Vector3(-40,-20,-40),Vector3(80,40,80))
	weather_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(weather_node)
# ---------- audience ----------
var people_mats=[]
func cheer(x:float): # 0 calm .. 1 everybody on their feet
	for m in people_mats: m.set_shader_parameter("excite",x)
func crowd(g,places):
	var who=["Male_Adult_01","Male_Adult_03","Male_Adult_05","Male_Adult_08","Male_Adult_11","Male_Adult_14","Female_Adult_01","Female_Adult_03","Female_Adult_05","Female_Adult_08","Female_Adult_11","Female_Adult_14"]
	var r=rng(11)
	var lists=[]
	for k in who: lists.append([])
	for p in places:
		if r.randf()<0.24: continue
		var mv=0 if r.randf()<0.42 else (1 if r.randf()<0.35 else (2 if r.randf()<0.62 else 3)) # clapping, cheering, relaxed, waving
		var s=r.randf_range(.95,1.05)
		lists[r.randi()%12].append([Transform3D(Basis(Vector3.UP,PI+r.randf_range(-.35,.35)).scaled(Vector3(s*r.randf_range(.95,1.06),s,s)),p+Vector3(r.randf_range(-.05,.05),0,-.42)),Color(r.randf(),mv/4.0,r.randf(),r.randf())])
	var n=0
	for k in 12:
		if lists[k].is_empty(): continue
		var me:Mesh=load("res://baked/people/%s.res"%who[k])
		for s in me.get_surface_count(): people_mats.append(me.surface_get_material(s))
		var mi=cloud(me,null,lists[k])
		remove_child(mi)
		g.add_child(mi)
		mi.lod_bias=1.5
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb=AABB(Vector3(-31,-1,-1),Vector3(62,9,12))
		n+=lists[k].size()
	print("  crowd ",n)
const POSTERS=["velox","nova","kestrel","orbita","meridian","apex"]
func tex(n): return load(TX+n+".jpg")
func rng(seed)->RandomNumberGenerator: var r=RandomNumberGenerator.new(); r.seed=seed; return r
func lap_time(what): print("  built ",what," ",Time.get_ticks_msec()-t0," ms"); t0=Time.get_ticks_msec()
func add_mesh(arr:Array,mat:Material,shadow:Variant=true)->MeshInstance3D:
	var am=ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr); am.surface_set_material(0,mat); var mi=MeshInstance3D.new(); mi.mesh=am; mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); return mi
func arrs(v,n,u,c,i)->Array:
	var a=[]; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX]=v; a[Mesh.ARRAY_NORMAL]=n; if u!=null: a[Mesh.ARRAY_TEX_UV]=u
	if c!=null: a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_INDEX]=i; return a
func galv()->StandardMaterial3D: # galvanised steel; the picture is made right here, not by a background thread
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(.66,.68,.69)
	m.metallic=0.35
	m.metallic_specular=0.5
	m.roughness=0.75
	m.uv1_triplanar=true
	m.uv1_world_triplanar=true
	m.uv1_scale=Vector3.ONE*0.7
	var fn=FastNoiseLite.new()
	fn.noise_type=FastNoiseLite.TYPE_CELLULAR
	fn.frequency=0.03
	fn.fractal_octaves=3
	var im=fn.get_seamless_image(256,256)
	im.convert(Image.FORMAT_RGB8)
	var b=im.get_data()
	for i in range(0,b.size(),3):
		var k=b[i]/255.0
		b[i]=int(lerpf(158,255,k))
		b[i+1]=int(lerpf(153,255,k))
		b[i+2]=int(lerpf(145,255,k))
	im=Image.create_from_data(256,256,false,Image.FORMAT_RGB8,b)
	im.generate_mipmaps()
	m.albedo_texture=ImageTexture.create_from_image(im)
	return m
func rail():
	steel.cull_mode=BaseMaterial3D.CULL_DISABLED
	# real W-beam section (312 mm tall, 83 mm deep), rolled from smooth curves
	var prof=[]; for q in 25:
		var t=q/24.0; var dp=0.0415*(1.0+cos(t*TAU*2.0)); if t<0.06 or t>0.94: dp=0.070
		else: dp=0.083*pow(0.5+0.5*cos((t-0.25)*TAU*2.0),0.75)
		prof.append(Vector2(-dp,0.44+t*0.312))
	for side in [-1.0,1.0]:
		for c in range(0,T.N,48):
			var v=PackedVector3Array(); var n=PackedVector3Array(); var idx=PackedInt32Array(); var cnt=mini(48,T.N-c)+1; var M=prof.size()
			for q in cnt:
				var i=(c+q)%T.N; var R=Vector3(T.rx[i],0,T.rz[i])*side; var P=Vector3(T.px[i],T.py[i]-0.42,T.pz[i])
				for m in M:
					var a=prof[maxi(m-1,0)]; var b=prof[mini(m+1,M-1)]; var e=(b-a).normalized(); v.append(P+R*(15.1+prof[m].x)+Vector3(0,prof[m].y,0)); n.append((-R*e.y+Vector3.UP*e.x).normalized())
			for q in cnt-1: for m in M-1: var a=q*M+m; idx.append_array([a,a+M,a+1,a+1,a+M,a+M+1] if side>0 else [a,a+1,a+M,a+1,a+M+1,a+M])
			add_mesh(arrs(v,n,null,null,idx),steel)
	# posts every 2 m with spacer, lap plates and bolts every 4 m
	var st=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box=func(s:Vector3,p:Vector3): var b=BoxMesh.new(); b.size=s; st.append_from(b,0,Transform3D(Basis(),p))
	box.call(Vector3(0.006,1.5,0.10),Vector3(0.12,0.02,0)); box.call(Vector3(0.055,1.5,0.006),Vector3(0.147,0.02,0.05)); box.call(Vector3(0.055,1.5,0.006),Vector3(0.147,0.02,-0.05)); box.call(Vector3(0.12,0.20,0.006),Vector3(0.06,0.596,0.045)); box.call(Vector3(0.12,0.20,0.006),Vector3(0.06,0.596,-0.045))
	var bolt=func(p:Vector3): var b=SphereMesh.new(); b.radius=0.016; b.height=0.02; b.radial_segments=5; b.rings=1; st.append_from(b,0,Transform3D(Basis(Vector3(0,0,1),PI/2),p))
	bolt.call(Vector3(-0.008,0.596,0)); for zz in [-0.10,0.10]: for yy in [0.50,0.69]: bolt.call(Vector3(-0.055,yy,zz+0.3))
	var pm=st.commit(); var per={}
	var s=0.0; while s<T.L-1.0:
		var f=T.frame(s); for side in [-1.0,1.0]:
			var R=f.r*side; var B=Basis(R,Vector3.UP,R.cross(Vector3.UP)); var key=int(s/140.0); if not per.has(key): per[key]=[]
			per[key].append(Transform3D(B,f.p+R*15.1+Vector3(0,-0.42,0)))
		s+=2.0
	for key in per: multi(pm,steel,per[key],520)
func multi(mesh:Mesh,mat,xf:Array,far=0.0,custom=null,shadow=true)->MultiMeshInstance3D:
	var mm=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_custom_data=custom!=null; mm.mesh=mesh; mm.instance_count=xf.size()
	for i in xf.size(): mm.set_instance_transform(i,xf[i]); if custom!=null: mm.set_instance_custom_data(i,custom[i])
	var mi=MultiMeshInstance3D.new(); mi.multimesh=mm; if mat!=null: mi.material_override=mat
	if far>0: mi.visibility_range_end=far+80
	mi.cast_shadow=1 if shadow else 0; add_child(mi); return mi
func poles():
	if not T.d.env.get("poles",false) and T.d.country!="France": return
	var sc=(load(PH+"modular_electricity_poles/modular_electricity_poles.gltf") as PackedScene).instantiate(); var pres=[]
	for name in ["preset_02","preset_03","preset_01"]:
		var by={}; var org=Vector3.ZERO
		for m in sc.find_children(name+"_*","MeshInstance3D",true,false): if m.name.ends_with("_pole"): org=m.position
		for m in sc.find_children(name+"_*","MeshInstance3D",true,false):
			if m.name.contains("fastener"): continue
			var mt=m.mesh.surface_get_material(0); if not by.has(mt): by[mt]=SurfaceTool.new(); by[mt].begin(Mesh.PRIMITIVE_TRIANGLES)
			var x=m.transform; x.origin-=org; by[mt].append_from(m.mesh,0,x)
		var im=ImporterMesh.new(); for mt in by: by[mt].index(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES,by[mt].commit_to_arrays(),[],{},mt)
		im.generate_lods(60,25,[]); pres.append(im.get_mesh())
	sc.free(); var list=[]; var K=1.42; var s=30.0; var q=0
	while s<T.L-20:
		var f=T.frame(s); var off=-19.7 if Pits.side(T)>0 or s>165.0 else -23.5; var p=f.p+f.r*off; if T.near(p.x,p.z)>16.7 and not (B.coast and T.land(p.x,p.z)<T.d.seaY+1.0):
			p.y=T.side_y(f.i,off)-0.15; var B=Basis(Vector3.UP,atan2(f.t.x,f.t.z)).scaled(Vector3.ONE*K); var mi=MeshInstance3D.new(); mi.mesh=pres[0 if q%4 else 1]; mi.transform=Transform3D(B,p); add_child(mi); list.append(mi.transform)
		else: list.append(null)
		s+=42.0; q+=1
	# four sagging wires from insulator to insulator, thin tubes
	var v=PackedVector3Array(); var n=PackedVector3Array(); var idx=PackedInt32Array(); var W=[Vector3(-0.5,5.93,0),Vector3(0.5,5.93,0),Vector3(-0.27,4.83,0),Vector3(0.27,4.83,0)]
	for i in list.size():
		var a=list[i]; var b=list[(i+1)%list.size()]; if a==null or b==null: continue
		for w in W:
			var A=a*w; var Z=b*w; var D=(Z-A).normalized(); var sd=D.cross(Vector3.UP).normalized(); var sag=0.45+A.distance_to(Z)*0.012; if A.distance_to(Z)>70: continue
			for g in 15:
				var t=g/14.0; var c=A.lerp(Z,t)-Vector3(0,sag*4*t*(1-t),0); var o=v.size()
				for e in 4: var an=e*PI/2; var nn=sd*cos(an)+Vector3.UP*sin(an); v.append(c+nn*0.012); n.append(nn)
				if g<14: for e in 4: var e2=(e+1)%4; idx.append_array([o+e,o+4+e,o+e2,o+e2,o+4+e,o+4+e2])
	var wm=ShaderMaterial.new(); wm.shader=load("res://shaders/wire.gdshader"); add_mesh(arrs(v,n,null,null,idx),wm,false)
func plinth(p,B,s,lo): # a stone footing so houses stand on sloping ground
	var m=StandardMaterial3D.new(); m.albedo_texture=tex("plastered_stone_wall_diff"); m.normal_enabled=true; m.normal_texture=tex("plastered_stone_wall_nor"); m.uv1_triplanar=true; m.uv1_scale=Vector3.ONE*0.4; m.albedo_color=Color(.8,.78,.74); var b=MeshInstance3D.new(); var bm=BoxMesh.new(); bm.size=Vector3(s.x*0.9,1.6,s.z*0.9); b.mesh=bm; b.material_override=m; b.transform=Transform3D(B,Vector3(p.x,lo-0.78,p.z)); add_child(b)
func panel_tex(text,bg,fg,w,h,fs)->ViewportTexture:
	var vp=SubViewport.new(); vp.size=Vector2i(w,h); vp.render_target_update_mode=SubViewport.UPDATE_ONCE; vp.disable_3d=true; add_child(vp); var c=ColorRect.new(); c.color=Color(bg); c.size=Vector2(w,h); vp.add_child(c); var l=Label.new(); l.text=text; l.size=Vector2(w,h); l.horizontal_alignment=1; l.vertical_alignment=1; l.add_theme_font_override("font",load("res://assets/fonts/ChakraPetch-700.woff2")); l.add_theme_font_size_override("font_size",fs); l.add_theme_color_override("font_color",Color(fg)); vp.add_child(l); return vp.get_texture()
func bx(par,s,p,mat,rot=Vector3.ZERO): var m=MeshInstance3D.new(); var b=BoxMesh.new(); b.size=s; m.mesh=b; m.position=p; m.rotation=rot; m.material_override=mat; par.add_child(m); return m

func poster(name)->StandardMaterial3D:
	var m=StandardMaterial3D.new()
	m.albedo_texture=load("res://assets/ads/%s.jpg"%name)
	m.roughness=0.42
	m.metallic_specular=0.35
	m.normal_enabled=true
	m.normal_texture=tex("asphalt_04_nor")
	m.normal_scale=0.08
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m
func plain(c:Color,metal:=0.0,rough:=0.6)->StandardMaterial3D:
	var m=StandardMaterial3D.new()
	m.albedo_color=c
	m.metallic=metal
	m.roughness=rough
	return m
func face(par,size:Vector2,pos:Vector3,mat,rot:=Vector3.ZERO):
	var f=MeshInstance3D.new()
	var qm=QuadMesh.new()
	qm.size=size
	f.mesh=qm
	f.material_override=mat
	f.position=pos
	f.rotation=rot
	par.add_child(f)
func beam(par,a:Vector3,b:Vector3,w:float,mat): # a square tube from a to b
	var d=b-a
	var m=MeshInstance3D.new()
	var bm=BoxMesh.new()
	bm.size=Vector3(w,d.length(),w)
	m.mesh=bm
	m.material_override=mat
	var y=d.normalized()
	var x=y.cross(Vector3(0,0,1) if absf(y.z)<0.9 else Vector3(1,0,0)).normalized()
	m.transform=Transform3D(Basis(x,y,x.cross(y)),(a+b)*0.5)
	par.add_child(m)
var side:Roadside
var bank:ShaderMaterial
func clear_bridges(): Roadside.keep_free(T,house_spots,T.road)
func roadside():
	side=Roadside.new()
	add_child(side)
	side.setup(self)
func signs():
	var dark=plain(Color(.09,.10,.11),0.5,0.45)
	var alu=plain(Color(.72,.74,.76),0.8,0.35)
	var concrete=plain(Color(.55,.54,.51),0.0,0.95)
	var lamp=plain(Color(.9,.9,.86),0.1,0.2)
	var q=0
	for b in T.d.boards:
		var g=Node3D.new()
		g.position=Vector3(b.x,b.y,b.z)
		g.rotation.y=b.r
		add_child(g)
		face(g,Vector2(9,3),Vector3(0,3.6,.125),poster(POSTERS[q%6]))
		bx(g,Vector3(9.0,3.0,.1),Vector3(0,3.6,.06),dark)
		# frame around the picture
		for y in [2.05,5.15]: bx(g,Vector3(9.24,.12,.2),Vector3(0,y,.08),alu)
		for x in [-4.56,4.56]: bx(g,Vector3(.12,3.22,.2),Vector3(x,3.6,.08),alu)
		# steelwork behind: posts, rails, braces, footings
		for x in [-3.4,0.0,3.4]:
			for z in [-.32,-.14]: bx(g,Vector3(.2,6.6,.025),Vector3(x,1.75,z),steel)
			bx(g,Vector3(.025,6.6,.18),Vector3(x,1.75,-.23),steel)
			beam(g,Vector3(x,4.3,-.3),Vector3(x,-.8,-2.3),.1,steel)
			beam(g,Vector3(x,1.9,-.3),Vector3(x,.3,-1.86),.07,steel)
			bx(g,Vector3(.7,.7,.7),Vector3(x,-.25,-.23),concrete)
			bx(g,Vector3(.6,.6,.6),Vector3(x,-.3,-2.2),concrete)
		for y in [2.5,3.3,4.1,4.9]: bx(g,Vector3(8.9,.09,.07),Vector3(0,y,-.05),steel)
		for x in [-3.4,0.0]:
			beam(g,Vector3(x,2.2,-.36),Vector3(x+3.4,4.9,-.36),.05,steel)
			beam(g,Vector3(x+3.4,2.2,-.36),Vector3(x,4.9,-.36),.05,steel)
		# walkway for the fitters, and lamps above
		bx(g,Vector3(9.0,.05,.6),Vector3(0,1.86,.42),steel)
		for x in [-4.4,-2.2,0.0,2.2,4.4]: bx(g,Vector3(.05,.18,.62),Vector3(x,1.77,.4),steel)
		for x in [-3.2,-1.07,1.07,3.2]:
			beam(g,Vector3(x,5.2,.05),Vector3(x,5.75,1.05),.045,dark)
			bx(g,Vector3(.62,.12,.24),Vector3(x,5.74,1.08),dark,Vector3(.55,0,0))
			bx(g,Vector3(.54,.02,.18),Vector3(x,5.675,1.05),lamp,Vector3(.55,0,0))
		q+=1
	# start gantry: two lattice towers and a lattice bridge
	var f=T.frame(0)
	var g=Node3D.new()
	g.position=f.p
	g.rotation.y=atan2(f.t.x,f.t.z)
	add_child(g)
	var W=15.5
	for s in [-1.0,1.0]:
		var c=Vector3(s*W,0,0)
		for x in [-.4,.4]:
			for z in [-.4,.4]: beam(g,c+Vector3(x,-.6,z),c+Vector3(x,8.7,z),.1,steel)
		for y in 9:
			for z in [-.4,.4]:
				beam(g,c+Vector3(-.4,y-.3,z),c+Vector3(.4,y+.6,z),.05,steel)
				beam(g,c+Vector3(-.4,y+.6,z),c+Vector3(.4,y+.6,z),.05,steel)
			for x in [-.4,.4]:
				beam(g,c+Vector3(x,y-.3,.4),c+Vector3(x,y+.6,-.4),.05,steel)
				beam(g,c+Vector3(x,y+.6,.4),c+Vector3(x,y+.6,-.4),.05,steel)
		bx(g,Vector3(1.8,.9,1.8),c+Vector3(0,-.35,0),concrete)
	for y in [6.35,8.55]:
		for z in [-.4,.4]: beam(g,Vector3(-W,y,z),Vector3(W,y,z),.1,steel)
	for i in range(-15,15):
		for z in [-.4,.4]: beam(g,Vector3(i,6.35 if i%2 else 8.55,z),Vector3(i+1,8.55 if i%2 else 6.35,z),.05,steel)
		beam(g,Vector3(i,8.55,-.4),Vector3(i+1,8.55,.4),.045,steel)
	var name_m=plain(Color.WHITE,0.0,0.45)
	name_m.albedo_texture=panel_tex("XJ 220 RACING   ·   START / FINISH","#0d1017","#f4f1e8",2048,152,92)
	name_m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for s in [-1.0,1.0]:
		bx(g,Vector3(20.4,1.62,.08),Vector3(0,7.45,s*.5),dark)
		face(g,Vector2(20.2,1.5),Vector3(0,7.45,s*.55),name_m,Vector3(0,0.0 if s>0 else PI,0))
		for e in [-1.0,1.0]:
			bx(g,Vector3(4.6,1.62,.08),Vector3(e*12.6,7.45,s*.5),dark)
			face(g,Vector2(4.5,1.5),Vector3(e*12.6,7.45,s*.55),poster("velox" if e*s>0 else "apex"),Vector3(0,0.0 if s>0 else PI,0))

func stand():
	var side=float(T.d.standSide)
	var f=T.frame(55)
	var g=Node3D.new()
	g.position=f.p+f.r*side*20.5+Vector3(0,-.4,0)
	g.basis=Basis.looking_at(-f.r*side,Vector3.UP)
	stand_pos=g.position
	add_child(g)
	var c=plain(Color(.9,.89,.86),0.0,0.92)
	c.albedo_texture=tex("plastered_stone_wall_diff")
	c.normal_enabled=true
	c.normal_texture=tex("plastered_stone_wall_nor")
	c.normal_scale=0.4
	c.uv1_triplanar=true
	c.uv1_world_triplanar=true
	c.uv1_scale=Vector3.ONE*.18
	var white=plain(Color(.86,.87,.88),0.2,0.4)
	var trim=plain(Color(.7,.07,.12),0.1,0.4)
	var under=plain(Color(.50,.52,.54),0.4,0.5)
	bx(g,Vector3(60,6,9),Vector3(0,-3,4),c)
	for k in 5: bx(g,Vector3(60,.9*(k+1),1.6),Vector3(0,.45*(k+1),k*1.6+.8),c)
	# aisles with steps and yellow edges
	var yellow=plain(Color(.85,.65,.08),0.0,0.7)
	for x in [-20.0,0.0,20.0]:
		for k in 4:
			bx(g,Vector3(1.3,.45,.5),Vector3(x,.9*(k+1)+.225,k*1.6+1.35),c)
			bx(g,Vector3(1.3,.02,.06),Vector3(x,.9*(k+1)+.46,k*1.6+1.13),yellow)
	# single bucket seats
	var seat=ArrayMesh.new()
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [[Vector3(.44,.05,.40),Vector3(0,.42,0),0.0],[Vector3(.44,.40,.05),Vector3(0,.64,.21),.16],[Vector3(.05,.10,.36),Vector3(-.21,.47,.01),0.0],[Vector3(.05,.10,.36),Vector3(.21,.47,.01),0.0],[Vector3(.06,.40,.06),Vector3(0,.20,.08),0.0]]:
		var bm=BoxMesh.new()
		bm.size=p[0]
		st.append_from(bm,0,Transform3D(Basis(Vector3.RIGHT,p[2]),p[1]))
	seat=st.commit()
	var places=[]
	for k in 5:
		for j in 100:
			var x=-29.2+j*.59
			if absf(absf(x)-20.0)<.95 or absf(x)<.95: continue
			places.append(Vector3(x,.9*(k+1),k*1.6+1.12))
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=seat
	mm.instance_count=places.size()
	for i in places.size(): mm.set_instance_transform(i,Transform3D(Basis(),places[i]))
	var seats=MultiMeshInstance3D.new()
	seats.multimesh=mm
	seats.material_override=plain(Color(.03,.13,.42),0.0,0.35)
	g.add_child(seats)
	# back wall, side walls with glass, roof on trusses
	bx(g,Vector3(60,8.6,.2),Vector3(0,4.2,8.75),white)
	for x in range(-28,29,4): bx(g,Vector3(.12,8.6,.12),Vector3(x,4.2,8.6),under)
	bx(g,Vector3(62,.14,11.4),Vector3(0,9.05,3.9),white,Vector3(-.06,0,0))
	bx(g,Vector3(62,.05,11.2),Vector3(0,8.94,3.9),under,Vector3(-.06,0,0))
	bx(g,Vector3(62.1,.75,.14),Vector3(0,9.28,-1.82),white)
	bx(g,Vector3(62.1,.12,.16),Vector3(0,8.86,-1.83),trim)
	for x in range(-30,31,10):
		bx(g,Vector3(.32,9,.32),Vector3(x,4.4,8.35),steel)
		var a=Vector3(x,8.8,-1.6)
		var b=Vector3(x,8.25,8.4)
		beam(g,a,b,.14,steel)
		beam(g,Vector3(x,8.35,-1.2),Vector3(x,6.9,8.4),.12,steel)
		for q in 6:
			var t0=q/6.0
			var t1=(q+1)/6.0
			beam(g,a.lerp(b,t0),Vector3(x,lerpf(8.35,6.9,t1),lerpf(-1.2,8.4,t1)),.07,steel)
	for z in [0.0,2.6,5.2,7.6]: bx(g,Vector3(61,.12,.08),Vector3(0,8.72-.06*(z+1.5),z),steel)
	var names=["nova","kestrel","velox","orbita","apex","meridian"]
	for i in 6: # sponsor panels along the front wall
		bx(g,Vector3(9.7,1.05,.06),Vector3(-25+i*10,.42,-.05),white)
		face(g,Vector2(3.0,1.0),Vector3(-25+i*10-3.2,.42,-.09),poster(names[i]),Vector3(0,PI,0))
		face(g,Vector2(3.0,1.0),Vector3(-25+i*10,.42,-.09),poster(names[(i+1)%6]),Vector3(0,PI,0))
		face(g,Vector2(3.0,1.0),Vector3(-25+i*10+3.2,.42,-.09),poster(names[i]),Vector3(0,PI,0))
	for x in range(-30,31,2): bx(g,Vector3(.05,1.1,.05),Vector3(x,1.45,.06),steel)
	for y in [1.25,1.6,1.98]: bx(g,Vector3(60,.05,.05),Vector3(0,y,.06),steel)
	# flags on the roof edge
	var cols=["b3121f","f4f4f4","1f3f7a","e9b923"]
	for i in 13:
		var x=-30+i*5
		beam(g,Vector3(x,9.4,-1.6),Vector3(x,12.2,-1.6),.05,white)
		var fm=plain(Color(cols[i%4]),0.0,0.8)
		fm.cull_mode=BaseMaterial3D.CULL_DISABLED
		bx(g,Vector3(1.3,.8,.02),Vector3(x+.67,11.75,-1.6),fm,Vector3(0,.25,0))
	crowd(g,places)
