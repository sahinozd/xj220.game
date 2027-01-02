class_name Test
# automatic checks only: --shots=<folder> takes pictures, --bench=<folder> times a drive, --race runs a whole race fast
static var active:=false; static var t:=0.0; static var plan:=[]; static var dir:=""; static var i:=0; static var times:=PackedFloat32Array(); static var kind:=""
static func start(g):
	for a in g.args:
		if a.begins_with("--shots="): kind="shots"; dir=a.substr(8); DirAccess.make_dir_recursive_absolute(dir)
		if a.begins_with("--bench="): kind="bench"; dir=a.substr(8)
		if a.begins_with("--builds="): kind="builds"
		if a=="--once": kind="once"
		if a.begins_with("--fx="): kind="fx"; dir=a.substr(5); DirAccess.make_dir_recursive_absolute(dir)
		if a.begins_with("--look="): kind="look"; dir=a.substr(7); DirAccess.make_dir_recursive_absolute(dir)
		if a=="--speed": kind="speed"
		if a.begins_with("--pops="): kind="pops"; dir=a.substr(7); DirAccess.make_dir_recursive_absolute(dir)
		if a.begins_with("--thumb="): kind="thumb"; dir=a.substr(8); DirAccess.make_dir_recursive_absolute(dir)
		if a.begins_with("--tour="): kind="tour"; dir=a.substr(7); DirAccess.make_dir_recursive_absolute(dir)
		if a.begins_with("--edit="): kind="edit"; dir=a.substr(7); DirAccess.make_dir_recursive_absolute(dir)
		if a=="--smooth": kind="smooth"
		if a.begins_with("--base="): kind="base"; dir=a.substr(7); DirAccess.make_dir_recursive_absolute(dir)
		if a=="--versus": kind="versus"
		if a.begins_with("--twin="): kind="twin"; dir=a.substr(7); DirAccess.make_dir_recursive_absolute(dir)
		if a=="--hands": kind="hands"
		if a.begins_with("--clear="): kind="clear"; dir=a.substr(8)
		if a.begins_with("--views="): kind="views"; dir=a.substr(8)
		if a.begins_with("--used="): kind="used"; dir=a.substr(7)
		if a.begins_with("--bridges="): kind="bridges"; dir=a.substr(10)
		if a.begins_with("--film="): kind="film"; dir=a.substr(7)
		if a.begins_with("--grid="): kind="grid"; dir=a.substr(7); DirAccess.make_dir_recursive_absolute(dir)
		if a=="--race": kind="race"
		if a.begins_with("--duel="): kind="duel"; dir=a.substr(7)
		if a.begins_with("--rostrum="): kind="rostrum"; dir=a.substr(10); DirAccess.make_dir_recursive_absolute(dir)
		if a=="--ab": kind="ab"
		if a=="--load": kind="load"
		if a=="--cost": kind="cost"
		if a=="--trace": kind="trace"
		if a=="--fades": kind="fades"
		if a.begins_with("--still="):
			kind="still"
			dir=a.substr(8)
		if a.begins_with("--burst="):
			kind="burst"
			dir=a.substr(8)
		if a.begins_with("--turn="):
			kind="turn"
			dir=a.substr(7)
		if a.begins_with("--objects="): kind="objects"; dir=a.substr(10)
		if a.begins_with("--plan="): for q in a.substr(7).split(";"): plan.append(q.split_floats(","))
	active=kind!=""; if not active: return
	if kind!="film" or not OS.has_feature("movie"): AudioServer.set_bus_mute(0,true)
	if kind=="load": g.bye()
	if kind=="thumb": thumb(g)
	if kind=="pops": pops(g)
	if kind=="builds": builds(g)
	if kind=="speed": speed(g)
	if kind=="look": look(g)
	if kind=="fx": fx(g)
	if kind=="once":
		for k in 5: await g.get_tree().process_frame
		print("ONCE ok")
		g.bye()
	if kind=="smooth": smooth(g)
	if kind=="base": base(g)
	if kind=="versus": versus(g)
	if kind=="twin": twin(g)
	if kind=="hands": hands(g)
	if kind=="grid": var gr=load("res://dev/grid.gd").new(); g.add_child(gr); gr.begin(g,dir)
	if kind=="bridges": var br=load("res://dev/bridges.gd").new(); g.add_child(br); br.begin(g,dir)
	if kind=="used": var us=load("res://dev/used.gd").new(); g.add_child(us); us.begin(g,dir)
	if kind=="views": var vw=load("res://dev/views.gd").new(); g.add_child(vw); vw.begin(g,dir)
	if kind=="clear":
		var clear=load("res://dev/clear.gd").new()
		g.add_child(clear)
		clear.begin(g,dir)
	if kind=="film":
		var film=load("res://dev/film.gd").new()
		g.add_child(film)
		film.begin(g,dir)
	if kind=="duel": duel(g)
	if kind=="rostrum": rostrum(g)
	if kind=="tour": tour(g)
	if kind=="edit": edit(g)
	if kind=="cost": cost(g)
	if kind=="trace": trace(g)
	if kind=="fades": fades(g)
	if kind=="still": still(g)
	if kind=="turn": turn(g)
	if kind=="burst": burst(g)
	if kind=="objects": objects(g)
	if kind=="shots": shots(g)
	elif kind=="bench": g.demo=true; g.start_race()
	elif kind=="race": race(g)
	elif kind=="ab": ab(g)
static func wanted()->bool: return Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--") and not a.begins_with("--at="))
static func snap(g,name): await RenderingServer.frame_post_draw; g.get_viewport().get_texture().get_image().save_jpg(dir+"/"+name+".jpg",.93); print("shot ",name)
static func shots(g):
	for k in 50: await g.get_tree().process_frame
	if plan.is_empty() or "--menu" in g.args: await snap(g,"menu")
	g.demo=true; g.start_race()
	if plan.is_empty(): plan=[[0,0],[250,0],[620,0],[1000,1],[1400,0],[1850,0]]
	for p in plan:
		var c=g.cars[0]; c.prog=p[0]; c.v=52; c.w=INF; g.chase_init=false; g.cam_mode=int(p[1]); for q in range(1,20): g.cars[q].prog=p[0]+(14.0*q if q<7 else 200.0+q*12); g.cars[q].v=52; g.cars[q].w=INF
		for k in 40: await g.get_tree().process_frame
		await snap(g,"s%04d_%d"%[int(p[0]),int(p[1])])
	if "--screens" in g.args:
		g.pause()
		for k in 5: await g.get_tree().process_frame
		await snap(g,"pause")
		g.resume()
		for k in 20:
			g.cars[k].prog=g.T.L*3-20-k*9
			g.cars[k].lap_idx=2
			g.cars[k].best=41.0+k
		for k in 330: await g.get_tree().process_frame
		await snap(g,"results")
	g.bye()
static func duel(g): # --duel=SKILL,RACES[,OPPONENTS]: a stand-in of fixed skill drives the player's car; do the opponents adapt to it?
	g.sfx.quiet=true; g.demo=true; g.teach=true; g.set_process(false)
	var q=dir.split_floats(",")
	if q.size()>2: g.rival=q[2] # how good the opponents are at first
	for r in int(q[1]):
		var before=g.rival; g.start_race(); g.cars[0].skill=q[0]; g.cars[0].rank=0.0; g.mode="race"
		var n=0; var t0=[]; var off=0
		while not g.cars.all(func(c): return c.done) and n<120*400:
			g.step(1.0/120); n+=1
			for c in g.cars: if c.offroad and c.pit==0: off+=1
			for o in g.world.side.falls: if not (o.q in t0): t0.append(o.q)
			if n%12==0: g.world.side.step(.1,[Vector3(1e6,0,0)])
			if g.cars[0].done and n>120*400: break
		for c in g.cars: if not c.done: print("NOT HOME car ",c.id," lap ",c.lap_idx," at ",snappedf(fposmod(c.prog,g.T.L),.1)," of ",g.T.L," x ",c.x," v ",c.v," pit ",c.pit," off ",c.offroad," fuel ",c.get("fuel")," damage ",c.get("dmg"))
		var S=g.standings(); var me=S.find(g.cars[0])+1
		print("DUEL %s skill %.2f race %d: place %2d, time %.1f, best rivals %s, rival %.3f -> %.3f, poles %d, off %.1f s, home %d"%[g.T.d.name,q[0],r+1,me,g.cars[0].finish_t,S.filter(func(c): return c.id>0).slice(0,3).map(func(c): return snappedf(c.finish_t,.1)),before,g.rival,t0.size(),off/120.0,g.cars.filter(func(c): return c.done).size()]+", least fuel %.1f"%g.cars.map(func(c): return c.fuel).min())
	g.bye()
static func intro(g,i): # --intro --pics=DIR: pictures of the start
	for a in g.args: if a.begins_with("--pics="): dir=a.substr(7); DirAccess.make_dir_recursive_absolute(dir)
	if dir=="": return
	AudioServer.set_bus_mute(0,true)
	for at in [.9,1.5,2.4,3.3,4.2,5.4,6.6]:
		while is_instance_valid(i) and i.t<at: await g.get_tree().process_frame
		if is_instance_valid(i): await snap(g,"i%02d"%int(at*10))
	if is_instance_valid(i): await i.over
	await g.get_tree().create_timer(1.5).timeout
	await snap(g,"menu"); g.bye()
static func rostrum(g): # the first three, from far and close
	for k in 20: await g.get_tree().process_frame
	g.demo=true; g.start_race(); g.mode="race"; g.show_results()
	for at in [1.5,4.0,8.5,12.0]:
		while g.podium.t<at: await g.get_tree().process_frame
		await snap(g,"r%02d"%int(at))
	g.set_process(false); var P=g.podium
	for q in 3:
		var m=P.mid+P.along*[0.0,2.15,-2.15][q]*1.0
		g.cam.look_at_from_position(m-P.out*3.1+P.along*.7+Vector3(0,2.5,0),m+Vector3(0,[2.2,1.95,1.7][q],0)); g.cam.fov=42
		for k in 6: await g.get_tree().process_frame
		await snap(g,"close%d"%q)
	g.bye()
static func race(g):
	g.sfx.quiet=true
	g.demo=true; g.start_race(); g.mode="race"; g.set_process(false); var n=0; var off=0; var stuck=0
	var t1=Time.get_ticks_msec()
	while not g.cars.all(func(c): return c.done) and n<120*400:
		g.step(1.0/120); n+=1
		for c in g.cars:
			if c.offroad: off+=1
		if n%1200==0: print("t ",n/120," lap ",g.cars[0].lap_idx," v ",g.cars[0].v," prog ",g.cars[0].prog," ms ",Time.get_ticks_msec()-t1)
	print("ms per step ",float(Time.get_ticks_msec()-t1)/n); var stops=g.cars.filter(func(c): return c.pit_lap==99).size(); print("RACE pits: stopped ",stops,", without fuel ",g.cars.filter(func(c): return c.fuel<=0.0).size(),", least left ",snappedf(g.cars.map(func(c): return c.fuel).min(),.1),", still in the lane ",g.cars.filter(func(c): return c.pit in [1,2]).size(),", makes in order ",g.standings().map(func(c): return c.team)," winner ",snappedf(g.standings()[0].finish_t,.1)); print("RACE simulated ",n/120.0," s; player place ",g.standings().find(g.cars[0])+1," time ",g.cars[0].finish_t," best ",g.cars[0].best," offroad steps ",off," finished ",g.cars.filter(func(c): return c.done).size(),"/20"); g.bye()
static func tick(g,dt):
	if kind=="bench" and t==0.0: RenderingServer.viewport_set_measure_render_time(g.get_viewport().get_viewport_rid(),true)
	if kind!="bench": return
	t+=dt; if t>3.0: times.append(dt*1000)
	if t>(9.0 if "--short" in g.args else 23.0):
		var s=Array(times); s.sort(); var sum=0.0; for x in s: sum+=x
		print("GPU ms %.1f CPU ms %.1f"%[RenderingServer.viewport_get_measured_render_time_gpu(g.get_viewport().get_viewport_rid()),RenderingServer.viewport_get_measured_render_time_cpu(g.get_viewport().get_viewport_rid())]); print("BENCH frames %d avg %.1f ms (%.0f fps) median %.1f p95 %.1f p99 %.1f max %.1f | res %s scale %.2f | draw calls %d prims %d vram %d MB"%[s.size(),sum/s.size(),1000*s.size()/sum,s[s.size()/2],s[int(s.size()*.95)],s[int(s.size()*.99)],s[-1],g.get_viewport().size,g.get_viewport().scaling_3d_scale,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576]); kind=""; g.bye()
static func ab(g):
	for k in 40: await g.get_tree().process_frame
	g.demo=true; g.start_race(); var vp=g.get_viewport(); var e=g.world.env; var W=g.world
	var vis=func(n,on): for c in W.parts[n]: if is_instance_valid(c) and c is Node3D: c.visible=on
	var T={"shadow":func(on): W.sun.shadow_enabled=on,"ssao":func(on): e.ssao_enabled=on,"glow":func(on): e.glow_enabled=on,"fog":func(on): e.fog_enabled=on,"grass":func(on): vis.call("grass",on),"forest":func(on): vis.call("forest",on),"land":func(on): vis.call("land",on),"road":func(on): vis.call("road",on),"rail":func(on): vis.call("rail",on),"poles":func(on): vis.call("poles",on),"houses":func(on): vis.call("houses",on),"stand":func(on): vis.call("stand",on),"cars":func(on): for c in g.cars: c.node.visible=on,"hud":func(on): g.ui.visible=on,"scale .5":func(on): vp.scaling_3d_scale=0.67 if on else 0.5,"no fsr2":func(on): vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if on else Viewport.SCALING_3D_MODE_BILINEAR}
	for place in [1000.0]:
		for q in 20: var c=g.cars[q]; c.prog=place+9.0*q; c.v=50; c.w=INF; c.x=(q%3-1)*4.0
		for k in 30: await g.get_tree().process_frame
		g.mode="paused"; var out=""
		for n in T:
			var a=0.0; var b=0.0; var pr=0
			for rep in 2:
				a+=await avg(g); pr=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME); T[n].call(false); b+=await avg(g); pr-=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME); T[n].call(true)
			out+="  %s %.1f->%.1f (%.1f) prims %d k\n"%[n,a/2,b/2,(a-b)/2,pr/1000]
		print("AB at ",place," prims ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"\n",out); g.mode="race"
	g.bye()
static func avg(g)->float:
	for k in 5: await g.get_tree().process_frame
	var t0=Time.get_ticks_usec()
	for k in 12: await g.get_tree().process_frame
	return (Time.get_ticks_usec()-t0)/12000.0
# GPU milliseconds at several resolutions and with parts switched off, at three places on the circuit
static func gpu(g)->float:
	var id=g.get_viewport().get_viewport_rid()
	for k in 8: await g.get_tree().process_frame
	var s=0.0
	for k in 16:
		await g.get_tree().process_frame
		s+=RenderingServer.viewport_get_measured_render_time_gpu(id)
	return s/16
static func cost(g):
	for k in 60: await g.get_tree().process_frame
	g.demo=true
	g.start_race()
	g.fixed_scale=true
	var vp=g.get_viewport()
	var W=g.world
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),true)
	print("window ",g.get_window().position," ",g.get_window().size," screen ",g.get_window().current_screen)
	for place in [250.0,1000.0]:
		for q in 20:
			var c=g.cars[q]
			c.prog=place+9.0*q
			c.v=50
			c.w=INF
			c.x=(q%3-1)*4.0
		g.mode="race"
		for k in 40: await g.get_tree().process_frame
		g.mode="paused"
		var out="COST at %d:"%place
		for s in [0.4,0.5,0.67,0.8,1.0]:
			vp.scaling_3d_scale=s
			out+="  %.2f=%.1f"%[s,await gpu(g)]
		vp.scaling_3d_scale=0.67
		var base=await gpu(g)
		out+="\n  at 0.67 base %.1f; saved without:"%base
		for n in ["land","road","rail","poles","houses","forest","grass","rocks","signs","stand"]:
			base=await gpu(g)
			var pr=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			for c in W.parts[n]: if is_instance_valid(c) and c is Node3D: c.visible=false
			out+=" %s %.1f"%[n,base-await gpu(g)]
			out+="(%dk)"%((pr-Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))/1000)
			for c in W.parts[n]: if is_instance_valid(c) and c is Node3D: c.visible=true
		base=await gpu(g)
		for c in g.cars: c.node.visible=false
		out+=" cars %.1f"%(base-await gpu(g))
		for c in g.cars: c.node.visible=true
		base=await gpu(g)
		var pr2=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		W.sun.shadow_enabled=false
		out+=" shadow %.1f"%(base-await gpu(g))
		out+="(%dk of %dk)"%[(pr2-Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))/1000,pr2/1000]
		W.sun.shadow_enabled=true
		for w in [["glow","glow_enabled"],["fog","fog_enabled"]]:
			base=await gpu(g)
			W.env.set(w[1],false)
			out+=" %s %.1f"%[w[0],base-await gpu(g)]
			W.env.set(w[1],true)
		base=await gpu(g)
		vp.msaa_3d=Viewport.MSAA_2X
		out+=" msaa4->2 %.1f"%(base-await gpu(g))
		vp.msaa_3d=Viewport.MSAA_4X
		print(out)
	g.bye()
# drives, and every 2.5 s freezes the picture for a moment to compare moving with standing still at the same place
static func trace(g):
	for k in 60: await g.get_tree().process_frame
	g.demo=true
	g.start_race()
	for a in g.args:
		if a.begins_with("--from="):
			for q in 20:
				g.cars[q].prog=float(a.substr(7))+14.0*q
				g.cars[q].v=50
				g.cars[q].w=INF
	g.fixed_scale=true
	var vp=g.get_viewport()
	vp.scaling_3d_scale=0.67
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),true)
	for n in (12 if "--full" in g.args else 5):
		for k in 90: await g.get_tree().process_frame
		var a=await gpu(g)
		var t1=await avg(g)
		g.mode="paused"
		var b=await gpu(g)
		var t2=await avg(g)
		g.ui.visible=false
		var c=await gpu(g)
		g.ui.visible=true
		g.mode="race"
		print("TRACE prog %d  driving gpu %.1f frame %.1f | frozen gpu %.1f frame %.1f | frozen no display %.1f | tris %dk"%[g.cars[0].prog,a,t1,b,t2,c,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1000])
	g.bye()
# close-ups of houses, stand, boards and gantry from the roadside
static func objects(g):
	for k in 60: await g.get_tree().process_frame
	g.demo=true
	g.start_race()
	g.set_process(false)
	g.ui.visible=false
	g.cam.fov=50
	var W=g.world
	var L=[]
	var last=Vector3.INF
	for h in W.house_spots:
		if h[0].distance_to(last)>30.0: L.append([h[0]+Vector3(0,3,0),26.0+h[1]])
		last=h[0]
	for b in g.T.d.boards.slice(0,3): L.append([Vector3(b.x,b.y+3,b.z),14.0])
	L.append([W.stand_pos+Vector3(0,4,0),17.0])
	L.append([W.stand_pos+Vector3(0,3,0),30.0])
	var i=0
	for o in L:
		var best=1e18
		var to=Vector3.FORWARD
		for q in g.T.N:
			var d=Vector3(g.T.px[q]-o[0].x,0,g.T.pz[q]-o[0].z)
			if d.length_squared()<best:
				best=d.length_squared()
				to=d
		var p=o[0]+to.normalized().rotated(Vector3.UP,.35)*o[1]
		p.y=maxf(o[0].y+0.5,g.T.land(p.x,p.z)+1.8)
		g.cam.look_at_from_position(p,o[0])
		W.follow(p,(o[0]-p).normalized())
		for k in 25: await g.get_tree().process_frame
		await snap(g,"o%02d"%i)
		i+=1
	g.bye()
# 1. anything switched off by distance must already be invisible; 2. no tree list may overflow; 3. near and far trees must look alike
static func fades(g):
	var W=g.world
	for k in 30: await g.get_tree().process_frame
	var checked=0
	var bad=0
	for c in W.get_children():
		if not (c is MultiMeshInstance3D) or c.visibility_range_end<=0.0: continue
		var m=c.material_override if c.material_override else c.multimesh.mesh.surface_get_material(0)
		if not (m is ShaderMaterial) or m.get_shader_parameter("d_out")==null: continue
		var out=float(m.get_shader_parameter("d_out"))
		if m.shader.resource_path.contains("leaf"): out+=float(m.get_shader_parameter("band"))
		var mid=(c.global_transform*c.get_aabb()).get_center()
		var r=0.0
		for i in c.multimesh.instance_count: r=maxf(r,(c.multimesh.get_instance_transform(i).origin-mid).length())
		checked+=1
		if out+r>c.visibility_range_end+0.01:
			bad+=1
			if bad<6: print("TOO EARLY ",m.shader.resource_path.get_file()," needs ",out+r," has ",c.visibility_range_end)
	print("FADES blocks checked ",checked," switched off too early ",bad)
	var top=[0,0,0]
	for s in range(0,int(g.T.L),6):
		var f=g.T.frame(s)
		W.follow(f.p+Vector3(0,2,0),f.t)
		for K in W.kinds:
			for q in 3:
				top[q]=maxi(top[q],100*K.mm[q].visible_instance_count/K.mm[q].instance_count) if K.x.size()>K.mm[q].instance_count else top[q]
	print("LISTS fullest near %d%% middle %d%% shadow %d%%"%top)
	g.demo=true
	g.start_race()
	g.ui.visible=false
	g.set_process(false)
	for c in g.cars: c.node.visible=false
	for a in g.args:
		if a.begins_with("--gain="):
			for K in W.kinds: K.im.set_shader_parameter("gain",float(a.substr(7)))
	for metres in [300.0,600.0,1000.0,1400.0]:
		var f=g.T.frame(metres)
		var p=f.p+Vector3(0,3,0)
		g.cam.look_at_from_position(p,p+f.t*10)
		W.follow(p+Vector3(9,0,0),f.t)
		W.follow(p,f.t)
		var pics=[]
		for way in 3: # detailed only, photographs only, none
			for K in W.kinds:
				K.im.set_shader_parameter("d_in",-100.0 if way==1 else 1e6)
				K.mm[0].visible_instance_count=0
				for s in K.mm[1].mesh.get_surface_count():
					var m=K.mm[1].mesh.surface_get_material(s)
					m.set_shader_parameter("d_in",-1.0)
					m.set_shader_parameter("d_out",1e5 if way==0 else -1e5)
			for k in 20: await g.get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im=g.get_viewport().get_texture().get_image()
			im.resize(240,126,Image.INTERPOLATE_LANCZOS)
			pics.append(im)
		var a=Vector3.ZERO
		var b=Vector3.ZERO
		var n=0
		for y in 126:
			for x in 240:
				var c0=pics[0].get_pixel(x,y)
				var c1=pics[1].get_pixel(x,y)
				var c2=pics[2].get_pixel(x,y)
				if absf(c0.g-c2.g)+absf(c0.r-c2.r)>.12 and absf(c1.g-c2.g)+absf(c1.r-c2.r)>.12:
					a+=Vector3(c0.r,c0.g,c0.b)
					b+=Vector3(c1.r,c1.g,c1.b)
					n+=1
		print("LOOK at %d: detailed %s  photograph %s  (%d points)"%[metres,(a/n*255).round(),(b/n*255).round(),n])
	g.bye()
# the title screen car from eight sides, close to the tyres
static func turn(g):
	for k in 40: await g.get_tree().process_frame
	g.ui.visible=false
	for q in 8:
		g.attract=q*TAU/8/0.16
		g.cam_init=false
		for k in 25: await g.get_tree().process_frame
		await snap(g,"t%d"%q)
	g.bye()
# still camera, wind frozen: move each switching distance and see whether the picture changes; if it does, that switch is a visible pop
static func still(g):
	g.fixed_scale=true
	g.demo=true
	g.start_race()
	g.ui.visible=false
	for k in 30: await g.get_tree().process_frame
	g.set_process(false)
	for c in g.cars: c.node.visible=false
	Engine.time_scale=0.0
	var W=g.world
	var sets={"nothing":[],"faded plants and grass +30 m":[],"land detail -40 m":[],"posts and rocks -60 m":[],"PLANTED: grass -25 m":[],"all trees around, also out of view":[]}
	for c in W.get_children():
		if not c is GeometryInstance3D: continue
		if c.visibility_range_begin>0.0: sets["land detail -40 m"].append([c,-40.0])
		if c.visibility_range_end<=0.0: continue
		if c.visibility_range_end==620.0: sets["land detail -40 m"].append([c,-40.0])
		elif c.visibility_range_end>=500.0: sets["posts and rocks -60 m"].append([c,-60.0])
		else:
			sets["faded plants and grass +30 m"].append([c,30.0])
			sets["PLANTED: grass -25 m"].append([c,-25.0])
	var worst={}
	for metres in [60.0,500.0,900.0,1350.0,1800.0,2100.0]:
		var f=g.T.frame(metres)
		var p=f.p+Vector3(0,3,0)
		g.cam.look_at_from_position(p,p+f.t*10)
		W.last_eye=Vector3.INF
		W.follow(p,f.t)
		pass
		var base=await gray(g)
		for n in sets:
			for e in sets[n]:
				if e[0].visibility_range_begin>0.0: e[0].visibility_range_begin+=e[1]
				if e[0].visibility_range_end>0.0: e[0].visibility_range_end+=e[1]
			if n.begins_with("all trees"):
				W.wide=0.5
				W.last_eye=Vector3.INF
				W.follow(p,f.t)
				pass
			var b=await gray(g)
			if W.wide>0.0:
				W.wide=0.0
				W.last_eye=Vector3.INF
				W.follow(p,f.t)
				pass
			for e in sets[n]:
				if e[0].visibility_range_begin>0.0: e[0].visibility_range_begin-=e[1]
				if e[0].visibility_range_end>0.0: e[0].visibility_range_end-=e[1]
			if n.begins_with("all trees") or n=="nothing": g.get_viewport().get_texture().get_image().save_png("%s/w%d_%s.png"%[dir,int(metres),n.left(3)])
			var cnt=0
			var top=0
			for q in b.size():
				var d=absi(b[q]-base[q])
				if d>10: cnt+=1
				top=maxi(top,d)
			if not worst.has(n): worst[n]=[]
			worst[n].append("%d/%d"%[cnt,top])
	print("STILL spots changed / strongest change of 255, of 14000 spots, at six places")
	for n in worst: print("STILL ",n," (",sets[n].size(),"): ",worst[n])
	Engine.time_scale=1.0
	g.bye()
static func gray(g)->PackedByteArray:
	for k in 22: await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im=g.get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_L8)
	im.resize(168,84,Image.INTERPOLATE_TRILINEAR)
	return im.get_data()
# two pictures right after each other at speed, at a few moments of a drive (run with --fixed-fps 60)
static func burst(g):
	g.demo=true
	g.start_race()
	var n=0
	for at in [380,560,760]:
		while n<at:
			n+=1
			await g.get_tree().process_frame
		for q in 2:
			await RenderingServer.frame_post_draw
			var im=g.get_viewport().get_texture().get_image()
			im.save_png("%s/b%d_%d.png"%[dir,at,q])
			n+=1
			if q==0: await g.get_tree().process_frame
	g.bye()
# the photograph for the circuit card
static func thumb(g):
	g.demo=true
	g.start_race()
	g.ui.visible=false
	var at=900.0
	for a in g.args: if a.begins_with("--from="): at=float(a.substr(7))
	var near=[] # other makes close by, different ones on every circuit
	var makes=[[1,2,3],[5,6,7],[9,10,11],[12,13,14],[15,16,17],[4,8]]
	for k in 6: var m=makes[(k+g.selected)%6]; near.append(m[g.selected%m.size()])
	for q in range(1,20): if not (q in near): near.append(q)
	for q in 20:
		var c=g.cars[q]
		var k=near.find(q)
		c.prog=at+(0.0 if q==0 else 4.2+6.6*k)
		c.x=-2.6 if q==0 else ([2.3,-2.4][k%2] if k<6 else c.x)
		c.v=50
		c.w=INF
	for k in 50: await g.get_tree().process_frame
	g.set_process(false)
	var f=g.T.frame(g.cars[0].prog-8.5)
	var p=f.p+f.r*3.2+Vector3(0,1.9,0)
	g.cam.fov=43
	g.cam.look_at_from_position(p,g.T.frame(g.cars[0].prog+22.0).p+Vector3(0,1.6,0))
	g.world.follow(p,f.t)
	for k in 12: await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im=g.get_viewport().get_texture().get_image()
	im.resize(960,int(960.0*im.get_height()/im.get_width()),Image.INTERPOLATE_LANCZOS)
	im.save_jpg("%s/%02d.jpg"%[dir,g.selected],.9)
	g.bye()
# walks through every menu and a short season with real button presses
static func press(g,name:String): # the button that calls this, by position in the list of clickable places
	pass
static func wait(g,n:int): for k in n: await g.get_tree().process_frame
static func finish_now(g,places:Array): # everybody just before the line in this order (numbers on the cars)
	for q in 20:
		var c=g.cars[places[q]]
		c.prog=g.T.L*3-20-q*9
		c.lap_idx=2
		c.best=41.0+q
		c.v=50
		c.pit=0
		c.pit_lap=99
	await g.get_tree().create_timer(9.0).timeout
static func tour(g):
	await wait(g,40)
	await snap(g,"01_menu")
	g.ui.show_screen("options")
	await wait(g,6)
	await snap(g,"02_options")
	g.open_select(true)
	await wait(g,8)
	await snap(g,"03_quick")
	g.season=null
	g.open_select(false)
	await wait(g,10)
	print("TOUR season starts in ",Career.COUNTRIES[g.career.at]," race ",g.career.next," screen ",g.ui.screen)
	await snap(g,"04_disc")
	g.player.radio=true
	g.player.scan()
	await wait(g,60)
	await snap(g,"05_radio")
	print("TOUR radio ",g.player.freq," station ",g.player.station)
	await g.go()
	print("TOUR circuit ",g.selected," ",g.T.d.name," mode ",g.mode," music in the race with the radio on: ",g.music.playing)
	g.count_t=0.05
	await wait(g,20)
	g.career.sel=0
	g.career.crash(1.0,g.rand_state)
	g.career.health[2]=.2
	g.career.health[6]=.5
	g.cars[0].prog=60.0
	g.cars[0].x=Pits.side(g.T)*Pits.BOX
	g.cars[0].v=0.0
	g.cars[0].fuel=22.0
	for q in range(1,20): g.cars[q].prog=200.0+q*11
	await wait(g,70)
	print("TOUR pit stop: filling ",g.cars[0].filling," fuel ",snappedf(g.cars[0].fuel,.1))
	await snap(g,"06_pit")
	await finish_now(g,[7,0,3,18,1,2,4,5,6,8,9,10,11,12,13,14,15,16,17,19])
	print("TOUR after the finish: ",g.ui.screen)
	await snap(g,"07_rostrum")
	g.to_results()
	await wait(g,8)
	await snap(g,"08_results")
	g.to_table()
	await wait(g,8)
	await snap(g,"09_table")
	print("TOUR prize ",g.career.last_prize," points ",g.career.pts," money ",g.career.money)
	g.open_repair()
	await wait(g,12)
	await snap(g,"10_repair")
	g.leave_repair()
	print("TOUR leaving with red parts: screen ",g.ui.screen," | ",g.note)
	for v in range(1,4):
		g.ui.workshop.turn(v)
		await wait(g,6)
		await snap(g,"10_repair%d"%v)
	for i in 8: if Career.state(g.career.health[i])==2: g.fix(i)
	g.leave_repair()
	await wait(g,8)
	print("TOUR leaving after replacing them: screen ",g.ui.screen," money ",g.career.money)
	await snap(g,"11_save")
	g.back_from_files()
	print("TOUR then: ",g.ui.screen," next circuit ",g.selected_next)
	g.career.next=3
	g.career.done=[0]
	g.carry_on()
	g.picked=8
	await wait(g,10)
	await snap(g,"12_map")
	g.travel()
	print("TOUR travel to USA: screen ",g.ui.screen," money ",g.career.money," at ",g.career.at," circuit ",g.selected_next," note ",g.note)
	g.career.at=0
	g.career.next=3
	g.career.money=100
	g.carry_on()
	await wait(g,6)
	await snap(g,"13_bankrupt")
	# red parts without money: the sponsor helps once
	var C=Career.new()
	C.money=500
	C.health[0]=.1
	g.career=C
	g.open_repair()
	g.ask_sponsor()
	print("TOUR sponsor: money ",C.money," engine ",C.health[0]," screen ",g.ui.screen)
	C.health[0]=.1
	g.ask_sponsor()
	print("TOUR sponsor again: screen ",g.ui.screen)
	C=Career.new()
	C.done=range(12)
	C.races=36
	for i in 20: C.pts[i]=(i*37)%97
	g.career=C
	g.carry_on_final()
	await wait(g,8)
	await snap(g,"14_final")
	g.bye()
static func key(k:int,shift:=false,ch:=0):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=true
	e.shift_pressed=shift
	e.unicode=ch
	Input.parse_input_event(e)
static func edit(g): # uses the track editor with the keyboard and its own buttons
	await wait(g,20)
	for i in 36: # every original must be complete as it is
		var E=Editor.new()
		E.game=g
		if Editor.recipes.is_empty(): Editor.recipes=FileAccess.open("res://data/sections.bin",FileAccess.READ).get_var()
		E.idx=i
		E.segs=Editor.recipes[i].segs.duplicate(true)
		E.refresh()
		if not E.closed or E.closing.size()>0: print("EDIT circuit ",i," is not complete: closed ",E.closed," used ",E.used,"/",E.segs.size())
		E.free()
	g.open_editor()
	var E=g.editor
	await wait(g,8)
	E.pick_track(28)
	await wait(g,4)
	await snap(g,"e1_choice")
	key(KEY_ENTER)
	await wait(g,8)
	await snap(g,"e2_desk")
	for i in 60: key(KEY_UP)
	await wait(g,3)
	var t0=Time.get_ticks_usec()
	E.bend(1)
	print("EDIT one bend in the middle takes ",(Time.get_ticks_usec()-t0)/1000," ms; at ",E.at," closed ",E.closed," used ",E.used,"/",E.segs.size()," way back ",E.closing.size())
	await wait(g,3)
	await snap(g,"e3_bend")
	E.bend(-1)
	print("EDIT bent back: used ",E.used,"/",E.segs.size()," way back ",E.closing.size())
	E.add()
	print("EDIT adding to a complete circuit: ",E.msg)
	E.wipe()
	E.wipe()
	print("EDIT cleared: ",E.segs.size()," sections, closed ",E.closed," way back ",E.closing.size())
	await wait(g,3)
	await snap(g,"e4_clear")
	# a small circuit drawn by hand
	for q in [[10,0,0],[5,3,0],[8,0,3],[6,4,0],[6,0,-3],[5,-4,0],[7,0,0],[4,5,0]]:
		for i in q[0]:
			E.add()
			if E.msg!="": print("EDIT add: ",E.msg)
			for k in absi(q[1]): E.bend(signi(q[1]))
			for k in absi(q[2]): E.hill(signi(q[2]))
	key(KEY_DOWN,true)
	await wait(g,2)
	print("EDIT jump to the start: ",E.at)
	E.bend(1)
	print("EDIT fixed part: ",E.msg)
	E.at=9
	for i in 6:
		E.obj=i
		E.at=9+i
		E.put(1.0)
		E.put(-1.0)
	E.airship()
	for c in "Hello from the airship": key(KEY_A,false,c.unicode_at(0))
	await wait(g,3)
	key(KEY_ENTER)
	await wait(g,3)
	E.fit()
	await wait(g,3)
	print("EDIT drawn: ",E.segs.size()," sections, closed ",E.closed," used ",E.used," way back ",E.closing.size()," message '",E.words,"' objects ",E.things.size())
	await snap(g,"e5_drawn")
	t0=Time.get_ticks_msec()
	await E.save()
	print("EDIT saved in ",Time.get_ticks_msec()-t0," ms: ",E.msg)
	await wait(g,3)
	await snap(g,"e6_saved")
	key(KEY_F1)
	await g.get_tree().create_timer(3.0).timeout
	while g.busy or g.mode!="count": await g.get_tree().process_frame
	print("EDIT practice: circuit ",g.T.d.name," ",snappedf(g.T.L,1)," m, cars ",g.field.size()," solo ",g.solo)
	await wait(g,40)
	await snap(g,"e7_start")
	g.count_t=.05
	g.cars[0].prog=190.0
	g.cars[0].v=20
	await wait(g,50)
	await snap(g,"e8_drive")
	var A=null
	for c in g.world.get_children(): if c is Airship: A=c
	g.set_process(false)
	var f=g.T.frame(40.0)
	g.cam.global_position=f.p+Vector3(0,3,0)
	g.cam.look_at(A.global_position)
	g.cam.fov=30
	g.ui.show_screen("off")
	await wait(g,10)
	await snap(g,"e9_airship")
	g.set_process(true)
	key(KEY_ESCAPE)
	await wait(g,10)
	print("EDIT back in the editor: ",g.editor.visible," sections ",E.segs.size())
	E.take(false)
	E.take(true)
	print("EDIT loaded again: ",E.segs.size()," sections, objects ",E.things.size()," message ",E.words," closed ",E.closed," way back ",E.closing.size())
	E.leave()
	g.set_own(true)
	await g.load_circuit(28)
	print("EDIT own track in the game: ",g.info(28).km," km, ",g.T.L)
	var dir=DirAccess.open("user://tracks_test") # the test's own folder
	for n in dir.get_files(): dir.remove(n)
	g.bye()
static func smooth(g): # how even the drive looks: time between pictures, and how far the car moves per picture against what its speed asks for
	quality(g)
	g.demo=true
	g.drivers_n=2 if g.args.has("--two") else 1
	if g.args.has("--two"):
		g.demo=false
		g.start_race()
		g.demo=true
		g.count_t=.05
	else: g.start_race()
	await g.get_tree().create_timer(14.0).timeout # the ladder settles here
	var times=[]
	var off=[]
	var last=Time.get_ticks_usec()
	var t0=last
	var c=g.cars[0]
	var was=c.node.position
	while last-t0<12000000:
		await RenderingServer.frame_post_draw
		var now=Time.get_ticks_usec()
		var dt=(now-last)/1000000.0
		times.append(dt*1000.0)
		var d=c.node.position.distance_to(was)
		if c.v>15.0: off.append(absf(d/c.v*1000.0-1000.0/60.0))
		was=c.node.position
		last=now
	times.sort()
	off.sort()
	var n=times.size()
	print("SMOOTH ",g.T.d.name," fps ",snappedf(n/12.0,.1)," median ",snappedf(times[n/2],.1)," ms, 99% ",snappedf(times[int(n*.99)],.1)," ms, longest ",snappedf(times[n-1],.1)," ms, pictures late (>25 ms) ",times.filter(func(t): return t>25.0).size()," | uneven movement: median ",snappedf(off[off.size()/2],.01)," ms, 95% ",snappedf(off[int(off.size()*.95)],.01)," ms | step ",g.level," scale ",snappedf(g.views()[0].scaling_3d_scale,.01)," gpu ",snappedf(g.gpu_ms(),.1)," hz ",DisplayServer.screen_get_refresh_rate(g.get_window().current_screen))
	g.bye()
static func base(g): # graphics time at three fixed places, at half the resolution: to compare two versions
	for k in 60: await g.get_tree().process_frame
	g.demo=true
	g.start_race()
	g.fixed_scale=true
	var vp=g.get_viewport()
	vp.scaling_3d_scale=.5
	for a in g.args:
		if a.begins_with("--edges="): g.set_edges(int(a.substr(8)))
		if a.begins_with("--res="): vp.scaling_3d_scale=float(a.substr(6))
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),true)
	var out="BASE %s"%g.get_window().size
	for place in [250.0,1000.0,1700.0]:
		for q in 20:
			var c=g.cars[q]
			c.prog=place+9.0*q
			c.v=50
			c.w=INF
			c.x=(q%3-1)*4.0
		g.mode="race"
		for k in 40: await g.get_tree().process_frame
		g.mode="paused"
		for k in 30: await g.get_tree().process_frame
		if g.args.has("--pics"): await snap(g,"base%d"%place)
		var s=0.0
		for k in 60:
			await g.get_tree().process_frame
			s+=RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
		out+="  %d: %.1f ms %.1fM"%[place,s/60.0,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1e6]
	print(out)
	g.bye()
static func versus(g): # what each saving brings, always switching to and fro within one run because the chip slows down when warm
	for k in 60: await g.get_tree().process_frame
	g.demo=true
	g.start_race()
	g.fixed_scale=true
	var vp=g.get_viewport()
	var W=g.world
	vp.scaling_3d_scale=.5
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),true)
	var old=load("res://shaders/grass_old.gdshader") if ResourceLoader.exists("res://shaders/grass_old.gdshader") else null
	var new=load("res://shaders/grass.gdshader")
	var turf=func(sh): for t in W.turf: for n in t.nodes: n.material_override.shader=sh
	var thin=func(f): for t in W.turf: for m in t.mm: m.visible_instance_count=int(m.instance_count*f)
	var L=[["short grass code",func(on): turf.call(new if on else old)],["grass 60%",func(on): thin.call(.6 if on else 1.0)],["msaa 2",func(on): vp.msaa_3d=Viewport.MSAA_2X if on else Viewport.MSAA_4X],["msaa off",func(on): vp.msaa_3d=Viewport.MSAA_DISABLED if on else Viewport.MSAA_4X],["coarser shapes 2.4",func(on): vp.mesh_lod_threshold=2.4 if on else 1.2],["coarser shapes 4",func(on): vp.mesh_lod_threshold=4.0 if on else 1.2],
		["shadows 58 m",func(on): W.sun.directional_shadow_max_distance=58.0 if on else 82.0],["soft shadow low",func(on): RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if on else RenderingServer.SHADOW_QUALITY_SOFT_HIGH)],["shadow map 2048",func(on): RenderingServer.directional_shadow_atlas_set_size(2048 if on else 4096,true)],["no glow",func(on): W.env.glow_enabled=not on],["no FSR",func(on): vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR if on else Viewport.SCALING_3D_MODE_FSR],["no dials",func(on): g.ui.visible=not on],["scale .4",func(on): vp.scaling_3d_scale=.4 if on else .5]]
	if old==null: L.pop_front()
	for place in [1000.0,1700.0]:
		for q in 20:
			var c=g.cars[q]
			c.prog=place+9.0*q
			c.v=50
			c.w=INF
			c.x=(q%3-1)*4.0
		g.mode="race"
		for k in 30: await g.get_tree().process_frame
		g.mode="paused"
		for o in L:
			var sum=[0.0,0.0]
			for r in 5:
				for on in [false,true]:
					o[1].call(on)
					for k in 5: await g.get_tree().process_frame
					for k in 9:
						await g.get_tree().process_frame
						sum[int(on)]+=RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())/45.0
			o[1].call(false)
			print("VS %d %-20s %.1f -> %.1f ms (%+.0f%%)"%[place,o[0],sum[0],sum[1],(sum[1]/sum[0]-1.0)*100.0])
	g.bye()
static func twin(g): # two players: the halves, the pit stop of the second, the result
	await wait(g,20)
	g.drivers_n=2
	g.drivers[0].name="Anna"
	g.drivers[1].name="Bo"
	g.season=null
	g.open_select(false)
	await g.go()
	await wait(g,40)
	await snap(g,"t1_start")
	g.count_t=.05
	await wait(g,10)
	for q in 20: g.cars[q].prog=300.0+q*12
	g.cars[g.SECOND].prog=700.0
	for q in [0,g.SECOND]: g.cars[q].v=45.0
	var a=InputEventKey.new()
	for k in [KEY_UP,KEY_W]:
		var e=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=true
		Input.parse_input_event(e)
	await wait(g,60)
	print("TWIN speeds with Up and W held: ",snappedf(g.cars[0].v,.1)," ",snappedf(g.cars[g.SECOND].v,.1))
	await snap(g,"t2_race")
	g.pause()
	await wait(g,8)
	await snap(g,"t3_pause")
	g.resume()
	await wait(g,8)
	g.career.sel=1
	g.career.crash(1.0,g.rand_state)
	g.career.healths[1][0]=.1
	await finish_now(g,[18,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,19])
	print("TWIN screen ",g.ui.screen," points ",g.career.pts," money ",g.career.money)
	g.to_results()
	await wait(g,6)
	await snap(g,"t4_results")
	g.open_repair()
	await wait(g,10)
	print("TWIN repair screen shows car ",g.career.sel," red parts ",g.career.any_red())
	await snap(g,"t5_repair")
	g.bye()
static func keyset(k:int,on:bool):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=on
	Input.parse_input_event(e)
static func hands(g): # drives with real key presses and mouse buttons
	await wait(g,20)
	g.solo=true # nobody in the way
	g.start_race()
	g.count_t=.05
	await wait(g,5)
	var c=g.cars[0]
	keyset(KEY_UP,true)
	await g.get_tree().create_timer(3.0).timeout
	print("HANDS automatic, arrow up 3 s: ",snappedf(c.v*3.6,1)," km/h gear ",c.gear)
	var x=c.x
	keyset(KEY_LEFT,true)
	await g.get_tree().create_timer(.4).timeout
	keyset(KEY_LEFT,false)
	print("HANDS steer left: ",snappedf(c.x-x,.01)," m")
	keyset(KEY_SHIFT,true)
	await g.get_tree().create_timer(.6).timeout
	print("HANDS turbo on ",c.turbo_on," left ",snappedf(c.turbo,.1))
	keyset(KEY_SHIFT,false)
	keyset(KEY_UP,false)
	g.drivers[0].gearbox=1
	c.v=0
	c.gear=1
	keyset(KEY_W,true)
	await g.get_tree().create_timer(4.0).timeout
	var v1=c.v
	keyset(KEY_E,true)
	await wait(g,3)
	keyset(KEY_E,false)
	await g.get_tree().create_timer(2.0).timeout
	print("HANDS manual: first gear ends at ",snappedf(v1*3.6,1)," km/h, second gear (",c.gear,") after 2 s ",snappedf(c.v*3.6,1))
	keyset(KEY_Q,true)
	await wait(g,3)
	keyset(KEY_Q,false)
	await wait(g,2)
	print("HANDS shifted back to ",c.gear)
	keyset(KEY_W,false)
	g.drivers[0].gearbox=0
	g.drivers[0].method=1
	c.v=20
	c.x=0
	var b=InputEventMouseButton.new()
	b.button_index=MOUSE_BUTTON_LEFT
	b.pressed=true
	Input.parse_input_event(b)
	for q in 12:
		var m=InputEventMouseMotion.new()
		m.relative=Vector2(25,0)
		Input.parse_input_event(m)
		await wait(g,2)
	print("HANDS mouse: throttle ",c.throttle," wheel ",snappedf(c.inp_steer,.01)," moved ",snappedf(c.x,.01)," m")
	b=b.duplicate()
	b.pressed=false
	Input.parse_input_event(b)
	g.drivers[0].method=0
	# into the box, fill up, and out again
	var s=Pits.box_at(0)
	c.prog=g.T.L+s
	c.x=Pits.side(g.T)*Pits.BOX
	c.v=0
	c.fuel=30.0
	await g.get_tree().create_timer(2.0).timeout
	var f=c.fuel
	keyset(KEY_UP,true)
	await g.get_tree().create_timer(1.5).timeout
	print("HANDS refuel 2 s: 30 -> ",snappedf(f,.1),", drives off at ",snappedf(c.v*3.6,1)," km/h (limit ",Pits.LIMIT*3.6,"), filling ",c.filling)
	c.fuel=0.0
	c.x=0
	await g.get_tree().create_timer(2.0).timeout
	print("HANDS empty tank with throttle held: throttle ",c.throttle," speed ",snappedf(c.v*3.6,1))
	keyset(KEY_UP,false)
	g.bye()
# drives with everything frozen in steps of one frame at top speed; a spot that jumps in one step while it hardly changes in the steps around it is a pop
static func pops(g):
	g.fixed_scale=true
	g.demo=true
	g.start_race()
	g.ui.visible=false
	for k in 30: await g.get_tree().process_frame
	g.set_process(false)
	for c in g.cars: c.node.visible=false
	Engine.time_scale=0.0
	if g.world.weather_mat: for c in g.world.find_children("*","GeometryInstance3D",true,false): if c.material_override==g.world.weather_mat: c.visible=false
	var W=192
	var H=96
	var found=[]
	var steps=0
	for from in [400.0,1100.0,1700.0]:
		var keep=[]
		var full=[]
		for n in 130:
			var f=g.T.frame(from+n*.12)
			var p=f.p+Vector3(0,2.2,0)
			g.cam.look_at_from_position(p,p+f.t*10)
			g.world.follow(p,f.t)
			for k in (8 if n==0 else 2): await g.get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im=g.get_viewport().get_texture().get_image()
			var s=im.duplicate()
			s.resize(W,H,Image.INTERPOLATE_LANCZOS)
			s.convert(Image.FORMAT_L8)
			keep.append(s.get_data())
			full.append(im)
			if full.size()>4: full[n-4]=null if not found.any(func(x): return x[1]==from and absi(x[2]-(n-4))<2) else full[n-4]
			if n<4: continue
			steps+=1
			for y in H*2/3: # the lowest third is road and verge rushing past
				for x in range(12,W-12):
					var i=y*W+x
					var jump=absi(keep[n-1][i]-keep[n-2][i])
					if jump<14: continue
					var calm=maxi(maxi(absi(keep[n-2][i]-keep[n-3][i]),absi(keep[n-3][i]-keep[n-4][i])),absi(keep[n][i]-keep[n-1][i]))
					if jump>calm*3+8: found.append([jump-calm,from,n-1,x,y])
			await g.get_tree().process_frame
		for q in found:
			if q[1]==from and q.size()==5 and full[q[2]]!=null and full[q[2]-1]!=null: q.append([full[q[2]-1],full[q[2]]])
	found.sort_custom(func(a,b): return a[0]>b[0])
	print("POPS track ",g.selected," jumps ",found.size()," in ",steps," steps; strongest ",found.slice(0,8).map(func(q): return q.slice(0,5)))
	var n=0
	var last=[]
	for q in found:
		if n>=4 or q.size()<6: continue
		if last.any(func(l): return l[0]==q[2] and absi(l[1]-q[3])<16): continue
		last.append([q[2],q[3]])
		var a:Image=q[5][0]
		var k=a.get_width()/float(W)
		var r=Rect2i(clampi(int(q[3]*k)-160,0,a.get_width()-320),clampi(int(q[4]*k)-110,0,a.get_height()-220),320,220)
		var o=Image.create(644,220,false,a.get_format())
		o.blit_rect(a,r,Vector2i.ZERO)
		o.blit_rect(q[5][1],r,Vector2i(324,0))
		o.save_png("%s/p%02d_%d.png"%[dir,g.selected,n])
		n+=1
	Engine.time_scale=1.0
	g.bye()
# loads circuits one after another, to find crashes that only happen now and then
static func builds(g):
	var t=Time.get_ticks_msec()
	var n=0
	var i=0
	for a in g.args: if a.begins_with("--builds="): i=int(a.substr(9))
	while Time.get_ticks_msec()-t<70000:
		await g.load_circuit(i%36)
		n+=1
		i+=1
		print("BUILDS ",n," last ",g.selected," memory ",int(OS.get_static_memory_usage()/1e6)," MB, nodes ",Performance.get_monitor(Performance.OBJECT_NODE_COUNT)," orphans ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	print("BUILDS done ",n)
	g.bye()
# turbo, off the road, and the crowd, with real key presses
static func hold(k:Key,down:bool):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
static func fx(g):
	await wait(g,30)
	g.start_race()
	g.count_t=0.05
	await wait(g,10)
	var best=0.0
	var at=600.0
	for s in range(300,int(g.T.L)-300,20): # the longest straight
		var c=0.0
		for q in 12: c=maxf(c,absf(g.T.k_at(s+q*15)))
		if best==0.0 or c<best:
			best=c
			at=s
	g.cars[0].prog=at
	g.cars[0].x=0.0
	g.cars[0].v=45.0
	hold(KEY_UP,true)
	hold(KEY_SHIFT,true)
	await wait(g,45)
	print("FX turbo ",g.cars[0].turbo_on," left ",g.cars[0].turbo," speed ",g.cars[0].v)
	await snap(g,"%02d_1turbo"%g.selected)
	hold(KEY_SHIFT,false)
	hold(KEY_LEFT,true)
	for k in 200:
		await g.get_tree().process_frame
		if absf(g.cars[0].x)>10.0: break
	hold(KEY_LEFT,false)
	await wait(g,16)
	print("FX off road ",g.cars[0].offroad," x ",g.cars[0].x)
	await snap(g,"%02d_2off"%g.selected)
	hold(KEY_UP,false)
	g.set_process(false)
	g.ui.visible=false
	for c in g.cars: c.node.visible=false
	var W=g.world
	var f=g.T.frame(55.0)
	g.cam.fov=30
	g.cam.look_at_from_position(f.p+Vector3(0,2.4,0),W.stand_pos+Vector3(0,3.4,0))
	W.follow(f.p,f.t)
	W.cheer(1.0)
	await wait(g,40)
	await snap(g,"%02d_3crowd"%g.selected)
	await g.get_tree().create_timer(.35).timeout
	await snap(g,"%02d_4crowd"%g.selected)
	g.bye()
# the same moments with another shadow setting: --q=quality,size,angle,split,sharpness
static func quality(g):
	for a in g.args:
		if a.begins_with("--q="):
			var v=a.substr(4).split_floats(",")
			RenderingServer.directional_soft_shadow_filter_set_quality(int(v[0]))
			RenderingServer.directional_shadow_atlas_set_size(int(v[1]),true)
			g.world.sun.light_angular_distance=v[2]
			g.world.sun.directional_shadow_split_1=v[3]
			g.get_viewport().fsr_sharpness=v[4]
static func look(g):
	quality(g)
	g.fixed_scale=true
	g.get_viewport().scaling_3d_scale=.8
	g.demo=true
	g.start_race()
	g.set_process(false)
	var rid=g.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var n=0
	for at in [900.0,1300.0]:
		var c=g.cars[0]
		c.prog=at
		c.x=-12.0 if n==0 else 0.0
		g.chase_init=false
		for k in 3:
			g.place_cars(.016)
			g.update_camera(.016)
		await wait(g,20)
		var t=0.0
		for k in 60:
			await g.get_tree().process_frame
			t+=RenderingServer.viewport_get_measured_render_time_gpu(rid)
		print("QUALITY at ",at," gpu ms ",snappedf(t/60,.1))
		await snap(g,"l%d"%n)
		n+=1
	g.bye()
# frames per second during a real race, with the automatic resolution at work
static func speed(g):
	quality(g)
	if g.args.has("--nospray"): for c in g.cars: c.fx.spray.visible=false
	if g.args.has("--noweather") and g.world.weather_node: g.world.weather_node.visible=false
	g.demo=true
	g.start_race()
	await g.get_tree().create_timer(9.0).timeout
	var all=[]
	var t0=Time.get_ticks_usec()
	var last=t0
	while Time.get_ticks_usec()-t0<9000000:
		await g.get_tree().process_frame
		var now=Time.get_ticks_usec()
		all.append((now-last)/1000.0)
		last=now
	all.sort()
	var vp=g.get_viewport()
	print("SPEED ",g.T.d.name," tier ",g.tier," fps ",snappedf(1000.0*all.size()/((last-t0)/1000.0),.1)," slowest 1% ",snappedf(all[int(all.size()*.99)],.1)," ms, scale ",snappedf(vp.scaling_3d_scale,.01)," gpu ",snappedf(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()),.1)," cpu ",snappedf(RenderingServer.viewport_get_measured_render_time_cpu(vp.get_viewport_rid()),.1))
	g.bye()
