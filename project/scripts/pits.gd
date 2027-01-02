class_name Pits
# The pit lane: a paved strip just past the start, between the road and the guard rail, across from the grandstand.
const FROM=14.0 # metres past the line
const TO=138.0
const LANE=9.9 # metres from the middle of the road: driving through
const BOX=12.3 # stopping
const GAP=12.5 # from one box to the next
const LIMIT=24.0 # nobody goes faster than this in the lane
const FLOW=15.0 # share of a full tank per second
static func side(T)->float: return -float(T.d.standSide)
static func along(T,prog:float)->float: return fposmod(prog+200.0,T.L)-200.0 # metres past the line, slightly negative just before it
static func inside(T,c)->bool:
	var s=along(T,c.prog)
	return s>FROM-4.0 and s<TO+4.0 and c.x*side(T)>8.0
static func box_at(team:int)->float: return 48.0+team*GAP
# ---------- what it looks like ----------
static func build(W):
	var T=W.T
	var sd=side(T)
	var asphalt=W.plain(Color(.60,.60,.62),0.0,.92-.45*W.B.wet)
	asphalt.albedo_texture=W.tex("asphalt_04_diff")
	asphalt.uv1_scale=Vector3(.3,.3,.3)
	asphalt.cull_mode=BaseMaterial3D.CULL_DISABLED
	var white=W.plain(Color(.86,.86,.84),0.0,.7)
	var yellow=W.plain(Color(.92,.70,.10),0.0,.7)
	var lay=func(a:float,b:float,from:float,to:float,lift:float,mat,taper:bool): # a ribbon beside the road, a and b metres out
		var v=PackedVector3Array()
		var n=PackedVector3Array()
		var u=PackedVector2Array()
		var idx=PackedInt32Array()
		var cnt=int(ceil((to-from)/2.0))+1
		for q in cnt:
			var s=minf(to,from+q*2.0)
			var f=T.frame(s)
			var o=b
			if taper: o=lerpf(a,b,smoothstep(0,16,minf(s-from,to-s)))
			for x in [a,o]:
				v.append(f.p+f.r*x*sd+Vector3(0,.022-.0006*x*x+lift,0))
				n.append(Vector3.UP)
				u.append(Vector2(x,s))
			if q<cnt-1:
				var i=q*2
				idx.append_array([i,i+1,i+2,i+1,i+3,i+2] if sd<0 else [i,i+2,i+1,i+1,i+2,i+3])
		var mi=W.add_mesh(W.arrs(v,n,u,null,idx),mat,false)
		return mi
	lay.call(6.9,14.3,FROM-14.0,TO+14.0,-.004,asphalt,true)
	lay.call(8.30,8.46,FROM+4.0,TO-4.0,.012,white,false) # between road and lane
	lay.call(11.05,11.13,FROM+22.0,TO-10.0,.012,white,false)
	for t in Career.TEAMS.size(): # one box per team, in the team's colour
		var s=box_at(t)
		var paint=W.plain(Color(Career.TEAMS[t][2]),0.0,.65)
		for q in [-4.6,4.6]: lay.call(11.13,13.9,s+q-.08,s+q+.08,.013,white,false)
		lay.call(13.55,13.9,s-4.5,s+4.5,.013,paint,false)
		lay.call(11.3,13.4,s+2.35,s+2.55,.013,yellow,false)
		var f=T.frame(s)
		var g=Node3D.new()
		g.position=f.p+f.r*sd*16.6+Vector3(0,-.35,0)
		g.basis=Basis.looking_at(f.r*sd,Vector3.UP) # local -z points away from the road
		W.add_child(g)
		# awning, pump, tool chest, tyres
		for x in [-4.0,4.0]:
			for z in [-3.2,-.2]: W.bx(g,Vector3(.09,3.1,.09),Vector3(x,1.55,z),W.steel)
		W.bx(g,Vector3(8.6,.10,3.8),Vector3(0,3.15,-1.6),paint,Vector3(.07,0,0))
		W.bx(g,Vector3(8.6,.55,.06),Vector3(0,3.02,.30),paint)
		var sign=W.plain(Color.WHITE,0.0,.6)
		sign.albedo_texture=W.panel_tex(Career.TEAMS[t][0].to_upper()+"   ·   "+Career.TEAMS[t][1].to_upper(),"#14171d","#f4f1e8",1024,72,44)
		W.face(g,Vector2(8.0,.50),Vector3(0,3.02,.345),sign)
		W.bx(g,Vector3(8.4,2.6,.06),Vector3(0,1.3,-3.3),W.plain(Color(.16,.17,.20),.1,.7))
		var red=W.plain(Color(.75,.10,.09),.2,.35)
		W.bx(g,Vector3(.62,1.55,.5),Vector3(2.4,.78,-.6),red)
		W.bx(g,Vector3(.50,.34,.02),Vector3(2.4,1.24,-.34),W.plain(Color(.88,.90,.86),0.0,.3))
		W.bx(g,Vector3(1.1,.95,.55),Vector3(-2.2,.48,-2.6),W.plain(Color(.12,.20,.42),.4,.4))
		var rub=W.plain(Color(.03,.03,.035),0.0,.9)
		for q in 4:
			var m=MeshInstance3D.new()
			var cy=CylinderMesh.new()
			cy.top_radius=.33
			cy.bottom_radius=.33
			cy.height=.27
			cy.radial_segments=20
			m.mesh=cy
			m.material_override=rub
			m.position=Vector3(-3.3+.0*q,.14+.28*q,-1.4)
			g.add_child(m)
	# signs before the entry and at the exit
	for q in [[FROM-46.0,"PIT  50 m","#14171d"],[FROM+2.0,"PIT LANE","#0f4a8a"]]:
		var f=T.frame(q[0])
		var g=Node3D.new()
		g.position=f.p+f.r*sd*15.9+Vector3(0,-.35,0)
		g.basis=Basis.looking_at(f.t,Vector3.UP) # the picture faces the cars that arrive
		W.add_child(g)
		W.bx(g,Vector3(.09,3.6,.09),Vector3(0,1.8,-.06),W.steel)
		W.bx(g,Vector3(2.4,.95,.06),Vector3(0,3.2,0),W.steel)
		var m=W.plain(Color.WHITE,0.0,.5)
		m.albedo_texture=W.panel_tex(q[1],q[2],"#f4f1e8",512,200,96)
		W.face(g,Vector2(2.3,.86),Vector3(0,3.2,.04),m)
static func spots(T)->Array: # no grass here: [middle, half width, half depth, angle]
	var out=[]
	var s=FROM-10.0
	while s<TO+12.0:
		var f=T.frame(s)
		out.append([f.p+f.r*side(T)*11.6,4.1 if s>FROM and s<TO else 2.4,3.6,atan2(f.r.x,f.r.z)-PI/2])
		s+=6.0
	for t in Career.TEAMS.size():
		var f=T.frame(box_at(t))
		out.append([f.p+f.r*side(T)*18.2,2.2,4.6,atan2(f.r.x,f.r.z)-PI/2])
	return out
static func near(T,x:float,z:float)->bool: # keeps shrubs away
	for q in 9:
		var f=T.frame(FROM-6.0+q*17.0)
		var v=Vector3(x,0,z)-f.p
		if absf(v.dot(f.t))<9.5 and absf(v.dot(f.r)*side(T)-14.0)<8.0: return true
	return false
