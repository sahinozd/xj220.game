class_name Roadside extends Node3D
# Bridges over the road, corner signs, and the poles that close the right-hand lane: where the original game had them (data/road.bin).
const KEEP=2.35 # a closed lane leaves the road up to here, in metres from the middle
var T:Track
var W
var spots:=[] # every pole: [metres, x, MultiMesh number, still standing]
var near:={} # the same by stretches of ten metres
var falls:=[] # poles that are flying
var stems:MultiMesh
static func read(index:int,T)->Dictionary:
	if index>=0 and index<36 and T.d.get("index",0)>=0:
		var f=FileAccess.open("res://data/road.bin",FileAccess.READ)
		return f.get_var()[index]
	var R={"bridges":[],"corners":[],"closed":[]} # own circuits: signs in the sharp bends
	var s=10.0
	while s<T.L-10.0:
		var k=T.k_at(s)
		if absf(k)>.0085: R.corners.append([s,-signf(k)])
		s+=20.0
	return R
static func limits(T,R:Dictionary): # how much of the road is open at every point
	T.lo.resize(T.N); T.lo.fill(-Track.HALF); T.hi.resize(T.N); T.hi.fill(Track.HALF)
	for c in R.closed:
		for q in range(int(c[0]/T.step),int(c[1]/T.step)+1):
			var s=q*T.step
			var x=lerpf(Track.HALF,KEEP,clampf(minf((s-c[0])/22.0,(c[1]-s)/16.0),0.0,1.0))
			if c[2]>0: T.hi[q%T.N]=x
			else: T.lo[q%T.N]=-x
static func keep_free(T,house_spots:Array,R:Dictionary): # nothing grows where a bridge comes down
	for b in R.bridges:
		var f=T.frame(b[0])
		for sd in [-1.0,1.0]:
			for o in [20.0,29.0,38.0,47.0,56.0]:
				var p=f.p+f.r*o*sd
				house_spots.append([Vector3(p.x,T.land(p.x,p.z),p.z),5.5,Vector3(1,.1,1),0.0])
func setup(world):
	W=world; T=W.T
	for b in T.road.bridges: bridge(b[0],b[1])
	corners()
	poles()
	for c in T.road.closed: notice(c[0]-46.0,c[2]); notice(c[0]-46.0,-c[2])
	return self
# ---------- a concrete road bridge with earth ramps on both sides ----------
func bridge(s:float,lanes:bool):
	var f=T.frame(s)
	var g=Node3D.new()
	var flat=Vector3(f.t.x,0,f.t.z).normalized()
	g.transform=Transform3D(Basis(Vector3.UP.cross(flat),Vector3.UP,flat),f.p)
	add_child(g)
	# local x across our road, z along it
	var con=W.plain(Color(.74,.73,.70),0.0,.92); con.albedo_texture=W.tex("clean_asphalt_diff"); con.uv1_triplanar=true; con.uv1_scale=Vector3.ONE*.22; con.albedo_color=Color(1.75,1.72,1.64)
	var dim=con.duplicate(); dim.albedo_color=Color(1.1,1.08,1.03)
	var dark=W.plain(Color(.06,.065,.07),.4,.5)
	var tar=W.plain(Color(.45,.45,.46),0.0,.95); tar.albedo_texture=W.tex("asphalt_04_diff"); tar.uv1_triplanar=true; tar.uv1_scale=Vector3.ONE*.3
	var H=6.3 # room below
	var D=4.6 # half the width of the deck
	var A=17.4 # where the walls stand, behind the guard rail
	var top=H+1.15
	W.bx(g,Vector3(A*2+2.4,.34,D*2),Vector3(0,top-.17,0),con)
	for z in [-3.4,-1.15,1.15,3.4]: W.bx(g,Vector3(A*2+1.0,.82,.62),Vector3(0,H+.41,z),dim)
	for sd in [-1.0,1.0]:
		# wall, bearing shelf and wing walls
		W.bx(g,Vector3(1.5,top+3.0,D*2+.5),Vector3(sd*(A+.75),top*.5-1.5,0),con)
		W.bx(g,Vector3(.9,.35,D*2+.3),Vector3(sd*(A-.2),H-.18,0),dim)
		for z in [-1.0,1.0]:
			var c=Vector3(sd*(A+.55),0,z*(D+.05))
			W.bx(g,Vector3(1.25,top+3.0,.9),c+Vector3(0,top*.5-1.5,0),con)
			W.bx(g,Vector3(1.45,.28,1.1),c+Vector3(0,top+.1,0),dim)
		ramp(g,s,sd,A+1.2,top,D,con)
	for z in [-1.0,1.0]: # parapet with a steel railing; the face shows the edge beam
		W.bx(g,Vector3(A*2+4.0,.95,.28),Vector3(0,top+.12,z*D),con)
		for y in [.78,1.08]: W.bx(g,Vector3(A*2+4.0,.07,.07),Vector3(0,top+y,z*D),dark)
		for i in range(-9,10): W.bx(g,Vector3(.07,.62,.07),Vector3(i*2.05,top+.85,z*D),dark)
	W.bx(g,Vector3(A*2+3.0,.03,D*2-.6),Vector3(0,top+.015,0),tar)
	# what the driver reads on it
	var tex=W.panel_tex("LANE CLOSED AHEAD   ·   KEEP LEFT" if lanes else String(T.d.name).to_upper(),"#c9a400" if lanes else "#0f4a2c","#14171d" if lanes else "#f4f1e8",1536,128,76)
	var m=W.plain(Color.WHITE,0.0,.5); m.albedo_texture=tex; m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	W.bx(g,Vector3(13.4,1.25,.08),Vector3(0,H+.66,-D-.2),dark)
	W.face(g,Vector2(13.2,1.1),Vector3(0,H+.66,-D-.25),m,Vector3(0,PI,0))
func ramp(g:Node3D,s:float,sd:float,from:float,top:float,D:float,con): # an earth bank that carries the road away from the bridge
	var st=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n=12; var reach=44.0
	var at=func(x:float,z:float)->float: var p=g.transform*Vector3(x*sd,0,z); return (T.land(p.x,p.z) if x>24.0 else minf(T.land(p.x,p.z),T.side_y(posmod(int(round((s+z)/T.step)),T.N),x*sd)))-g.position.y
	# stop in time if another part of the circuit comes close
	for q in n+1:
		var p=g.transform*Vector3((from+reach*q/n)*sd,0,0)
		if T.near(p.x,p.z)<from+2.0 and q>1 and T.near(p.x,p.z)<from+reach*q/n-4.0: reach=maxf(8.0,reach*(q-2)/n); break
	var rows=[]
	for q in n+1:
		var u=float(q)/n; var x=from+reach*u; var y=lerpf(top-.12,at.call(x,0.0)+.02,smoothstep(0.0,1.0,u)) if reach>20.0 else top-.12
		var row=[]
		for e in [[-1.0,1],[-1.0,0],[1.0,0],[1.0,1]]:
			if e[1]==0: row.append(Vector3(x*sd,y,e[0]*(D-.1)))
			else:
				var z=e[0]*(D+maxf(0.0,y-at.call(x,e[0]*D))*1.35+.6); row.append(Vector3(x*sd,minf(y,at.call(x,z))-.35,z))
		rows.append(row)
	for q in n:
		for e in 3:
			var a=rows[q][e]; var b=rows[q+1][e]; var c=rows[q][e+1]; var d=rows[q+1][e+1]
			for v in ([a,b,c,b,d,c] if sd>0 else [a,c,b,b,c,d]): st.set_color(Color(.5,0,0)); st.add_vertex(g.transform*v) # the ground is drawn by its place in the world
	st.generate_normals()
	var mi=MeshInstance3D.new(); mi.mesh=st.commit(); if W.bank==null: W.bank=W.ground_mat(false) # the same ground as around it
	mi.material_override=W.bank; add_child(mi)
	# the open ends: a concrete wall along our road that follows the slope, and one where the bank has to stop short
	wall(g,sd,from-.5,from+.12,rows[0],con)
	if reach<=20.0: wall(g,sd,from+reach-.12,from+reach+.4,rows[n],con)
func wall(g:Node3D,sd:float,x0:float,x1:float,row:Array,con):
	var st=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1); var foot=-4.0
	for p in row: foot=minf(foot,p.y-3.0)
	var quad=func(a:Vector3,b:Vector3,c:Vector3,d:Vector3): for v in [a,b,c,a,c,d]: st.add_vertex(v)
	for e in 3:
		var a:Vector3=row[e]; var b:Vector3=row[e+1]; var up=Vector3.UP*.2; var p=[]
		for x in [x0,x1]: for v in [a,b]: p.append(Vector3(x*sd,v.y,v.z)+up); p.append(Vector3(x*sd,foot,v.z))
		quad.call(p[0],p[2],p[3],p[1]); quad.call(p[4],p[6],p[7],p[5]); quad.call(p[0],p[2],p[6],p[4])
	st.generate_normals()
	var m=con.duplicate(); m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var mi=MeshInstance3D.new(); mi.mesh=st.commit(); mi.material_override=m; g.add_child(mi)
# ---------- signs ----------
static func arrows(kind:int)->ImageTexture: # 0 >>, 1 <<, 2 the lanes ahead: the right one ends
	var w=256; var h=224 if kind<2 else 256; var im=Image.create(w,h,false,Image.FORMAT_RGBA8)
	var white=Color(.94,.94,.92); var black=Color(.03,.03,.035); var yellow=Color(.96,.74,.05)
	for y in h:
		for x in w:
			var c=black
			if kind<2:
				var q=x if kind==0 else w-1-x
				var v=q+absf(y-h*.5)*.78
				if (v>62 and v<118) or (v>166 and v<222): c=white
				if x<7 or y<7 or x>w-8 or y>h-8: c=white
			else:
				c=yellow
				for q in [[56,0],[116,0]]: # two lanes go on
					if absf(x-q[0])<9 and y>70 and y<222: c=black
					if y>28 and y<=76 and absf(x-q[0])<(y-28)*.52: c=black
				if absf(x-178)<9 and y>112 and y<222: c=black # and one stops
				if y>98 and y<=116 and absf(x-178)<32: c=Color(.75,.04,.04)
				if x<8 or y<8 or x>w-9 or y>h-9: c=black
			im.set_pixel(x,y,c)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
func sheet(kind:int)->StandardMaterial3D:
	var m=W.plain(Color.WHITE,0.0,.42); m.albedo_texture=arrows(kind); m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.emission_enabled=true; m.emission_texture=m.albedo_texture; m.emission_energy_multiplier=.30 if W.B.night else .05 # the foil throws the light back
	return m
func stand_mesh(w:float,h:float,y:float,low:float)->ArrayMesh: # frame, back and legs; the board itself is a second mesh
	var st=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put=func(size:Vector3,at:Vector3): var b=BoxMesh.new(); b.size=size; st.append_from(b,0,Transform3D(Basis(),at))
	put.call(Vector3(w+.06,h+.06,.05),Vector3(0,y,-.04))
	for x in [-w*.32,w*.32]: put.call(Vector3(.09,y+h*.5+low,.09),Vector3(x,(y+h*.5-low)*.5,-.11))
	for e in [-h*.28,h*.28]: put.call(Vector3(w*.9,.07,.05),Vector3(0,y+e,-.085))
	return st.commit()
func post(s:float,x:float)->Transform3D: # beside the road, facing who comes
	var f=T.frame(s); var p=f.p+f.r*x; p.y=T.side_y(f.i,x)
	var back=-Vector3(f.t.x,0,f.t.z).normalized()
	return Transform3D(Basis(Vector3.UP.cross(back),Vector3.UP,back),p)
func corners():
	var at=[[],[]]
	for c in T.road.corners:
		var s=c[0]; var sd=c[1]; var x=sd*16.5
		if W.near_stand(T.frame(s).p.x+T.frame(s).r.x*x,T.frame(s).p.z+T.frame(s).r.z*x): continue
		if sd==Pits.side(T) and Pits.along(T,s)>-10.0 and Pits.along(T,s)<Pits.TO+16.0: continue
		var X=post(s,x)
		if T.near(X.origin.x,X.origin.z)<15.2: continue # no room: the next piece of road is there
		if W.blocked(X.origin,.6): continue
		X.basis=X.basis.rotated(Vector3.UP,sd*.16) # a little towards the road
		at[0 if sd<0 else 1].append(X)
	var steel=stand_mesh(2.3,2.0,2.05,.6)
	var q=QuadMesh.new(); q.size=Vector2(2.3,2.0); q.center_offset=Vector3(0,2.05,0)
	if at[0].size()+at[1].size()>0: W.multi(steel,W.steel,at[0]+at[1],700.0)
	for e in 2: if at[e].size()>0: W.multi(q,sheet(e),at[e],900.0,null,false)
func notice(s:float,sd:float):
	if s<0.0: s+=T.L
	var X=post(s,sd*16.2)
	if W.blocked(X.origin,.4) or T.near(X.origin.x,X.origin.z)<14.9: return
	var q=QuadMesh.new(); q.size=Vector2(2.1,2.1); q.center_offset=Vector3(0,2.5,0)
	W.multi(stand_mesh(2.1,2.1,2.5,.6),W.steel,[X],700.0); W.multi(q,sheet(2),[X],900.0,null,false)
# ---------- poles ----------
func poles():
	for c in T.road.closed:
		var s=c[0]+2.0
		while s<c[1]:
			var i=int(s/T.step)%T.N; var x=T.hi[i] if c[2]>0 else T.lo[i]
			spots.append([s,x,0.0,true]); s+=3.4 if s<c[0]+22.0 or s>c[1]-16.0 else 6.5
	if spots.is_empty(): return
	var sh=Shader.new()
	sh.code="shader_type spatial; varying float y; void vertex(){ y=VERTEX.y; } void fragment(){ vec3 c=vec3(.78,.03,.03); if((y>.34&&y<.56)||(y>.80&&y<1.0)) c=vec3(.93); if(y<.09) c=vec3(.025); ALBEDO=c; ROUGHNESS=y<.09?.9:.45; EMISSION=c*(y<.09?0.0:%s); }"%(".22" if W.B.night else ".02")
	var st=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot=CylinderMesh.new(); foot.top_radius=.17; foot.bottom_radius=.24; foot.height=.09; foot.radial_segments=14
	st.append_from(foot,0,Transform3D(Basis(),Vector3(0,.045,0)))
	var stem=CylinderMesh.new(); stem.top_radius=.062; stem.bottom_radius=.075; stem.height=1.06; stem.radial_segments=12; stem.rings=1
	st.append_from(stem,0,Transform3D(Basis(),Vector3(0,.60,0)))
	var m=ShaderMaterial.new(); m.shader=sh
	var xf=[]
	for q in spots.size():
		xf.append(home(q)); var b=int(spots[q][0]/10.0)
		if not near.has(b): near[b]=[]
		near[b].append(q)
	stems=W.multi(st.commit(),m,xf).multimesh
func home(q:int)->Transform3D:
	var f=T.frame(spots[q][0]); return Transform3D(Basis(Vector3.UP,q*1.7),f.p+f.r*spots[q][1]+Vector3(0,.01,0))
func hit(c)->bool: # does this car knock over a pole? called for every step
	if spots.is_empty(): return false
	var s=fposmod(c.prog,T.L); var b=int(s/10.0); var any=false
	if not (near.has(b) or near.has(b+1) or near.has(b-1)): return false
	for e in [b-1,b,b+1]:
		if not near.has(e): continue
		for q in near[e]:
			var p=spots[q]
			if p[3] and absf(p[0]-s)<2.35 and absf(p[1]-c.x)<1.06:
				p[3]=false; any=true
				var f=T.frame(p[0])
				falls.append({"q":q,"t":0.0,"p":f.p+f.r*p[1]+Vector3(0,.4,0),"v":f.t*c.v*randf_range(.55,.95)+f.r*(signf(p[1]-c.x)*randf_range(1.0,4.5))+Vector3(0,randf_range(2.0,5.5),0),"w":Vector3(randf()-.5,randf()-.5,randf()-.5).normalized()*randf_range(7,15),"b":Basis(),"low":f.p.y+.10})
	return any
func step(dt:float,eyes:Array): # flying poles; they are put back once nobody is near
	for n in range(falls.size()-1,-1,-1):
		var o=falls[n]; o.t+=dt
		if o.t<5.0:
			if o.v.length()>.15:
				o.v.y-=9.8*dt; o.p+=o.v*dt
				if o.w.length()>.05: o.b=(Basis(o.w.normalized(),o.w.length()*dt)*o.b).orthonormalized()
				if o.p.y<o.low: o.p.y=o.low; o.v=Vector3(o.v.x*.72,absf(o.v.y)*.32 if absf(o.v.y)>1.0 else 0.0,o.v.z*.72); o.w*=.6
				stems.set_instance_transform(o.q,Transform3D(o.b,o.p-o.b.y*.5))
		elif o.t>12.0 and eyes.all(func(e): return e.distance_to(home(o.q).origin)>260.0):
			stems.set_instance_transform(o.q,home(o.q)); spots[o.q][3]=true; falls.remove_at(n)
func reset():
	for o in falls: stems.set_instance_transform(o.q,home(o.q)); spots[o.q][3]=true
	falls.clear()
