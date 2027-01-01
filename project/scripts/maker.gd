class_name Maker
# Makes a whole circuit from a list of road sections: the course, the land around it and the places of trees, houses, rocks and boards.
# The recipe is the one the first 24 circuits were made with, so new circuits and those from the track editor fit in with them.
const SEG=20.0 # metres per section
const RISE=0.9 # metres of height per step of a section's gradient
const HALF=7.0; const BARRIER=14.7
const KINDS={
	"blossom":{"fields":true,"mount":330.0,"mix":[["blossom",.3],["conifer",.44],["broadleaf",.16],["bush",.1]],"houses":"jp","rocks":90,"dens":1.0},
	"palm":{"fields":false,"mount":120.0,"mix":[["palm",.45],["scrub",.55]],"houses":"desert","rocks":320,"dens":1.0},
	"coast":{"fields":true,"mount":120.0,"mix":[["bush",.55],["conifer",.25],["broadleaf",.2]],"houses":"country","rocks":170,"dens":0.45},
	"alpine":{"fields":false,"mount":420.0,"mix":[["snowpine",.8],["conifer",.2]],"houses":"alpine","rocks":110,"dens":1.0},
	"rocky":{"fields":false,"mount":300.0,"mix":[["bush",.5],["broadleaf",.3],["scrub",.2]],"houses":"alpine","rocks":420,"dens":0.55},
	"maple":{"fields":false,"mount":360.0,"mix":[["broadleaf",.55],["conifer",.35],["bush",.1]],"houses":"alpine","rocks":120,"dens":1.0}}
const HOUSES={"country":[24,["country","country","barn"]],"jp":[22,["jp","jp"]],"desert":[14,["desert"]],"alpine":[18,["chalet","chalet"]]}
# the same chance machine as before, number for number
class Dice:
	var s:int
	func _init(seed:int): s=seed&0xffffffff; if s==0: s=1
	func n()->float:
		s=(s^(s<<13))&0xffffffff
		s=s^(s>>17)
		s=(s^(s<<5))&0xffffffff
		return s/4294967296.0
static var tab:=PackedFloat32Array()
static func table():
	if tab.size()>0: return
	var r=Dice.new(4242)
	var t=PackedFloat32Array()
	t.resize(65536)
	for i in 65536: t[i]=r.n()
	tab=t
static func mn(x:float,y:float)->float:
	var xi=floori(x)
	var yi=floori(y)
	var fx=x-xi
	var fy=y-yi
	var ux=fx*fx*(3.0-2.0*fx)
	var uy=fy*fy*(3.0-2.0*fy)
	var a=(yi&255)*256
	var b=((yi+1)&255)*256
	var c=xi&255
	var d=(xi+1)&255
	return lerpf(lerpf(tab[a+c],tab[a+d],ux),lerpf(tab[b+c],tab[b+d],ux),uy)
static func mf(x:float,z:float,o:int)->float:
	var a=0.5
	var s=0.0
	var f=1.0
	for q in o:
		s+=a*mn(x*f,z*f)
		f*=2.0
		a*=0.5
	return s
static func ridged(x:float,z:float)->float:
	var s=0.0
	var a=0.5
	var f=1.0
	var n=0.0
	for q in 5:
		var v=1.0-absf(2.0*mn(x*f,z*f)-1.0)
		s+=a*v*v
		n+=a
		f*=2.02
		a*=0.5
	return s/n
static func imul(a:int,b:int)->int: return (((a&0xffffffff)*(b&0xffff))+((((a&0xffffffff)*((b>>16)&0xffff))&0xffff)<<16))&0xffffffff
static func h2(a:int,b:int)->float:
	var h=(imul(a,374761393)+imul(b,668265263))&0xffffffff
	h=imul(h^(h>>13),1274126177)
	return float(h^(h>>16))/4294967296.0
static func field_at(x:float,z:float)->Vector2: # which field, metres to its edge
	var ca=cos(.37)
	var sa=sin(.37)
	var u=(x*ca-z*sa)/105.0
	var v=(x*sa+z*ca)/105.0
	var iu=floori(u)
	var iv=floori(v)
	var d1=1e9
	var d2=1e9
	var id=0.0
	for du in range(-1,2):
		for dv in range(-1,2):
			var cu=iu+du
			var cv=iv+dv
			var h=h2(cu,cv)
			var d=Vector2(u-(cu+0.15+0.7*h),v-(cv+0.15+0.7*h2(cv+17,cu-9))).length()
			if d<d1:
				d2=d1
				d1=d
				id=h
			elif d<d2: d2=d
	return Vector2(id,(d2-d1)*105.0*0.5)
# ---------- from sections to points ----------
# where every section starts: x, height, z and the heading there; one more than there are sections
static func walk(segs:Array)->Array:
	var out=[]
	var x=0.0
	var z=0.0
	var y=0.0
	var h=0.0
	for s in segs:
		out.append([x,y,z,h])
		var dh=float(s[0])*TAU/64.0
		h+=dh*0.5
		x+=sin(h)*SEG
		z-=cos(h)*SEG
		h+=dh*0.5
		y+=float(s[1])*RISE
	out.append([x,y,z,h])
	return out
static func points(segs:Array)->Array: # a closed loop; the small gap at the end is spread over the lap
	var w=walk(segs)
	var n=segs.size()
	var e=w[n]
	var pts=[]
	for i in n:
		var f=float(i)/n
		pts.append(Vector3(w[i][0]-e[0]*f,w[i][1]-e[1]*f,w[i][2]-e[2]*f))
	var ys=pts.map(func(p): return p.y)
	for i in n: pts[i].y=(ys[(i-1+n)%n]+2.0*ys[i]+ys[(i+1)%n])/4.0
	return pts
# ---------- the circuit ----------
var N:int; var L:float; var step:float; var px:=PackedFloat32Array(); var py:=PackedFloat32Array(); var pz:=PackedFloat32Array(); var tx:=PackedFloat32Array(); var ty:=PackedFloat32Array(); var tz:=PackedFloat32Array(); var rx:=PackedFloat32Array(); var rz:=PackedFloat32Array(); var k:=PackedFloat32Array()
var cx:float; var cz:float; var size:float; var min_y:float; var max_y:float; var coast_x:float; var sea_y:float; var env:Dictionary; var K:Dictionary; var coarse:=PackedInt32Array(); var dunes:bool; var coast:bool
var cpx:=PackedFloat32Array(); var cpz:=PackedFloat32Array()
static func sm(a:float,b:float,x:float)->float: return smoothstep(a,b,x)
static func at(P:Array,t:float)->Vector3:
	var n=P.size()
	var q=n*t
	var i=floori(q)
	var w=q-i
	var a:Vector3=P[posmod(i-1,n)]
	var b:Vector3=P[posmod(i,n)]
	var c:Vector3=P[posmod(i+1,n)]
	var d:Vector3=P[posmod(i+2,n)]
	var t0=(c-a)*0.5
	var t1=(d-b)*0.5
	return b+t0*w+(-3.0*b+3.0*c-2.0*t0-t1)*w*w+(2.0*b-2.0*c+t0+t1)*w*w*w
func course(P:Array):
	const D=3000
	var len=PackedFloat64Array([0.0])
	var last=at(P,0.0)
	var sum=0.0
	for i in range(1,D+1):
		var c=at(P,float(i)/D)
		sum+=c.distance_to(last)
		len.append(sum)
		last=c
	L=sum
	N=maxi(300,roundi(L/3.0))
	step=L/N
	for A in [px,py,pz,tx,ty,tz,rx,rz,k]: A.resize(N)
	var lo=Vector3(1e9,1e9,1e9)
	var hi=-lo
	var j=0
	for i in N:
		var want=float(i)/N*sum
		while j<D and len[j+1]<=want: j+=1
		var t=(j+(want-len[j])/maxf(1e-9,len[j+1]-len[j]))/D
		var p=at(P,t)
		px[i]=p.x
		py[i]=p.y
		pz[i]=p.z
		lo=lo.min(p)
		hi=hi.max(p)
		var v=(at(P,minf(1.0,t+1e-4))-at(P,maxf(0.0,t-1e-4))).normalized()
		tx[i]=v.x
		ty[i]=v.y
		tz[i]=v.z
		var hl=Vector2(v.x,v.z).length()
		rx[i]=-v.z/hl
		rz[i]=v.x/hl
	var k0=PackedFloat32Array()
	k0.resize(N)
	for i in N:
		var b=(i+1)%N
		k0[i]=-(tz[i]*tx[b]-tx[i]*tz[b])/(Vector2(tx[i],tz[i]).length()*Vector2(tx[b],tz[b]).length())/step
	for i in N:
		var s=0.0
		for o in range(-4,5): s+=k0[(i+o+N)%N]
		k[i]=s/9.0
	for i in range(0,N,4):
		coarse.append(i)
		cpx.append(px[i])
		cpz.append(pz[i])
	cx=(lo.x+hi.x)*.5
	cz=(lo.z+hi.z)*.5
	size=maxf(hi.x-lo.x,hi.z-lo.z)
	min_y=lo.y
	max_y=hi.y
	coast_x=hi.x+60.0
	sea_y=lo.y-16.0
func nearest(x:float,z:float)->Vector2: # metres to the centre line, number of the point there
	var best=1e18
	var bi=0
	for j in coarse.size():
		var dx=cpx[j]-x
		var dz=cpz[j]-z
		var d=dx*dx+dz*dz
		if d<best:
			best=d
			bi=j
	var c=bi*4
	bi=c
	for o in range(-4,5):
		var i=posmod(c+o,N)
		var d=(px[i]-x)*(px[i]-x)+(pz[i]-z)*(pz[i]-z)
		if d<best:
			best=d
			bi=i
	return Vector2(sqrt(best),bi)
func frame(s:float)->Array: # place, direction, right
	var f=fposmod(s,L)/step
	var i=mini(N-1,int(f))
	var j=(i+1)%N
	var a=f-i
	return [Vector3(lerpf(px[i],px[j],a),lerpf(py[i],py[j],a),lerpf(pz[i],pz[j],a)),Vector3(lerpf(tx[i],tx[j],a),lerpf(ty[i],ty[j],a),lerpf(tz[i],tz[j],a)).normalized(),Vector3(lerpf(rx[i],rx[j],a),0,lerpf(rz[i],rz[j],a)).normalized()]
func natural(x:float,z:float)->float:
	if dunes: return 7.0*sin(x*0.016+z*0.006)*sin(z*0.012-x*0.004)+3.0*sin(x*0.05+z*0.03)
	return 4.5*sin(x*0.011+0.4)*cos(z*0.009)+2.2*sin(x*0.027+z*0.019)+1.1*sin(x*0.07-z*0.05)
func height(x:float,z:float,nr:Vector2)->float:
	var d=nr.x
	var y=py[int(nr.y)]
	var ref=lerpf(y*0.8-0.6,(min_y+max_y)*0.5*0.6,sm(90,420,d))
	var h=ref+natural(x,z)
	var ring=sm(size*0.55+120.0,size*0.55+650.0,Vector2(x-cx,z-cz).length())
	if coast: ring*=1.0-sm(-380,-80,x-coast_x)
	if ring>0.0: h+=ring*K.mount*(0.3+0.7*mf(x*0.003,z*0.003,4) if dunes else 0.25+0.95*ridged(x*0.0024+11.0,z*0.0024-5.0))
	h+=(mf(x*0.006+31.0,z*0.006,3)-0.5)*9.0*sm(60,200,d)
	var near=y-0.6
	var o=minf(lerpf(near,h,sm(HALF+10.0,HALF+90.0,d)),near+maxf(0.0,d-(HALF+10.0))*0.35)
	if coast: o=lerpf(o,sea_y-22.0,sm(0,34,x-coast_x+(mf(z*0.0045+3.0,x*0.0011,3)-0.5)*60.0))
	return o
func ground(x:float,z:float)->float: return height(x,z,nearest(x,z))
func side_clear(s:float,side:float,off:float)->bool:
	var f=frame(s)
	var p=f[0]+f[2]*side*off
	return nearest(p.x,p.z).x>off-4.0
func houses()->Array:
	var r=Dice.new(55+N)
	var out=[]
	var H=HOUSES[K.houses]
	var st=H[1]
	var tries=0
	while out.size()<H[0] and tries<H[0]*60:
		tries+=1
		var s=r.n()*L
		var side=-1.0 if r.n()<0.5 else 1.0
		var off=70.0+pow(r.n(),1.3)*480.0
		var f=frame(s)
		var p=f[0]+f[2]*side*off
		var nr=nearest(p.x,p.z)
		if nr.x<60.0: continue
		var y0=height(p.x,p.z,nr)
		if absf(ground(p.x+8.0,p.z)-y0)+absf(ground(p.x,p.z+8.0)-y0)>2.2: continue
		if coast and y0<sea_y+3.0: continue
		if out.any(func(b): return Vector2(b.x-p.x,b.z-p.z).length()<35.0): continue
		var cnt=1+int(r.n()*3.0)
		var rot=r.n()*6.283
		for q in cnt:
			var kind=st[int(r.n()*st.size())]
			var w=7.0+r.n()*(10.0 if kind=="barn" else 6.0)
			var d=6.0+r.n()*5.0
			if K.houses!="desert": r.n()
			var hx=p.x+cos(rot)*q*16.0
			var hz=p.z+sin(rot)*q*16.0
			out.append({"x":hx,"y":ground(hx,hz),"z":hz,"r":rot+(PI/2*int(r.n()*2.0) if q else 0.0),"room":maxf(w,d)*0.9})
	return out
func forest(H:Array)->Array:
	var r=Dice.new(777+N)
	var out=[]
	var R0=size*0.5+620.0
	var mix=K.mix
	var tries=0
	while out.size()<2600 and tries<36400:
		tries+=1
		var x:float
		var z:float
		if r.n()<0.55:
			var s=r.n()*L
			var side=-1.0 if r.n()<0.5 else 1.0
			var off=BARRIER+7.0+pow(r.n(),1.4)*330.0
			var f=frame(s)
			x=f[0].x+f[2].x*side*off+(r.n()-0.5)*30.0
			z=f[0].z+f[2].z*side*off+(r.n()-0.5)*30.0
		else:
			var a=r.n()*6.283
			var rr=sqrt(r.n())*R0
			x=cx+cos(a)*rr
			z=cz+sin(a)*rr
		var nr=nearest(x,z)
		if nr.x<BARRIER+6.0: continue
		if nr.y<60 and nr.x<70.0: continue
		var free=true
		for b in H:
			if Vector2(b.x-x,b.z-z).length()<b.room:
				free=false
				break
		if not free: continue
		var woods=sm(0.5,0.6,mf(x*0.005+3.0,z*0.005-2.0,4))
		var p=0.05+woods*0.9
		var u=r.n()
		var acc=0.0
		var kind=mix[0][0]
		for m in mix:
			acc+=m[1]
			if u<=acc:
				kind=m[0]
				break
		var sc=1.0
		if K.fields and nr.x>40.0:
			var f=field_at(x,z)
			if f.x<0.72:
				if f.y<3.2:
					p=0.8
					kind="bush" if r.n()<0.72 else mix[0][0]
					if kind=="bush": sc=1.2+r.n()*0.7
				else: p=0.0
		if dunes and kind=="palm": p*=sm(0.45,0.6,mf(x*0.01+9.0,z*0.01,3))*1.6
		if r.n()>p*K.dens: continue
		var y=height(x,z,nr)
		if coast and y<sea_y+2.5: continue
		var rot=r.n()*6.283
		out.append([kind,x,y-0.15,z,lerpf(0.75,1.25,r.n())*sc,rot])
	return out
func rocks()->Array:
	var r=Dice.new(321+N)
	var out=[]
	var R0=size*0.5+600.0
	var tries=0
	while out.size()<K.rocks and tries<K.rocks*30:
		tries+=1
		var a=r.n()*6.283
		var rr=sqrt(r.n())*R0
		var x=cx+cos(a)*rr
		var z=cz+sin(a)*rr
		var nr=nearest(x,z)
		if nr.x<BARRIER+4.0: continue
		if r.n()>sm(0.45,0.62,mf(x*0.008-7.0,z*0.008,3))+0.04: continue
		var q=(1.2 if dunes else 0.7)+pow(r.n(),3.0)*(7.0 if dunes else 3.2)
		var sx=q*(0.8+r.n()*0.5)
		for w in 5: r.n()
		var y=height(x,z,nr)
		if coast and y<sea_y-4.0: continue
		r.n()
		out.append([sx,0.0,0.0,0.0,0.0,sx,0.0,0.0,0.0,0.0,sx,0.0,x,y-q*0.25,z,1.0])
	return out
func boards(own:=[])->Array:
	var out=[]
	var q=0
	var s=180.0
	while s<L-120.0:
		var side=1.0 if q%2 else -1.0
		q+=1
		if side_clear(s,side,HALF+17.0) and not own.any(func(o): return absf(o-s)<45.0):
			var f=frame(s)
			var p=f[0]+f[2]*side*(HALF+11.0)
			var to=-f[2]*side*0.6-f[1]*0.8
			out.append({"x":p.x,"y":p.y-0.4,"z":p.z,"r":atan2(to.x,to.z)})
		s+=230.0
	return out
# objects placed in the track editor: [kind, section, side]; the ones without room are counted in d.lost
func place(list:Array,n:int,kind:String)->Array:
	var out=[]
	for t in list:
		if t[0]==kind: out.append([(float(t[1])+.5)/n*L,float(t[2])])
	return out
func ground_at(s:float,side:float,off:float)->Vector3:
	var f=frame(s)
	var p=f[0]+f[2]*side*off
	return Vector3(p.x,ground(p.x,p.z),p.z)
func own_houses(list:Array,H:Array):
	for q in list:
		if not side_clear(q[0],q[1],46.0):
			lost+=1
			continue
		var p=ground_at(q[0],q[1],42.0)
		H.append({"x":p.x,"y":p.y,"z":p.z,"r":0.0,"room":13.0})
func own_trees(list:Array,out:Array,kinds:Array,count:int,big:float):
	var r=Dice.new(99+N)
	for q in list:
		if not side_clear(q[0],q[1],38.0):
			lost+=1
			continue
		for i in count:
			var p=ground_at(q[0]+(r.n()-.5)*20.0,q[1],21.5+r.n()*13.0)
			var kind=kinds[int(r.n()*kinds.size())]
			out.append([kind,p.x,p.y-.15,p.z,(.85+.4*r.n())*big,r.n()*6.283])
func own_rocks(list:Array,out:Array,q0:float,off:float):
	for q in list:
		if not side_clear(q[0],q[1],off+6.0):
			lost+=1
			continue
		var p=ground_at(q[0],q[1],off)
		out.append([q0,0.0,0.0,0.0,0.0,q0,0.0,0.0,0.0,0.0,q0,0.0,p.x,p.y-q0*.25,p.z,1.0])
func own_boards(list:Array,out:Array):
	for q in list:
		if not side_clear(q[0],q[1],HALF+17.0):
			lost+=1
			continue
		var f=frame(q[0])
		var p=f[0]+f[2]*q[1]*(HALF+11.0)
		var to=-f[2]*q[1]*.6-f[1]*.8
		out.append({"x":p.x,"y":p.y-.4,"z":p.z,"r":atan2(to.x,to.z)})
var lost:=0
# def: name, country, note, num, index, env, segs, and for tracks from the editor: things ([kind, section, side, ...]), airship text
static func make(def:Dictionary)->Dictionary:
	table()
	var M=Maker.new()
	M.env=def.env
	M.K=KINDS[def.env.tree]
	M.dunes=def.env.get("dunes",false)
	M.coast=def.env.get("coast",false)
	M.course(points(def.segs))
	var gn=641
	var ge=1600.0
	var g=PackedFloat32Array()
	g.resize(gn*gn)
	var rows=[]
	rows.resize(gn)
	var job=func(j:int):
		var row=PackedFloat32Array()
		row.resize(gn)
		var z=M.cz-ge+j*5.0
		for i in gn:
			var x=M.cx-ge+i*5.0
			row[i]=M.height(x,z,M.nearest(x,z))
		rows[j]=row
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(job,gn))
	var all=PackedFloat32Array()
	for row in rows: all.append_array(row)
	var H=M.houses()
	var own=def.get("things",[])
	var ns:int=def.segs.size()
	M.own_houses(M.place(own,ns,"house"),H)
	var trees=M.forest(H)
	var rocks=M.rocks()
	var mine=M.place(own,ns,"board")
	var boards=M.boards(mine.map(func(q): return q[0]))
	if own.size()>0:
		var tall=M.K.mix.filter(func(m): return not m[0] in ["bush","scrub"]).map(func(m): return m[0])
		M.own_trees(M.place(own,ns,"trees"),trees,tall if tall.size()>0 else ["broadleaf"],5,1.0)
		M.own_trees(M.place(own,ns,"bush"),trees,["scrub" if M.dunes else "bush"],7,1.3)
		M.own_rocks(M.place(own,ns,"rock"),rocks,1.6,20.0)
		M.own_rocks(M.place(own,ns,"boulder"),rocks,4.2,26.0)
		M.own_boards(mine,boards)
	var d={"name":def.name,"country":def.country,"note":def.note,"num":def.get("num",1),"index":def.get("index",-1),"env":def.env,"poles":def.env.get("poles",false),
		"N":M.N,"L":M.L,"step":M.step,"PX":M.px,"PY":M.py,"PZ":M.pz,"RX":M.rx,"RZ":M.rz,"K":M.k,"cx":M.cx,"cz":M.cz,"size":M.size,"coastX":M.coast_x,"seaY":M.sea_y,"minY":M.min_y,"maxY":M.max_y,
		"houses":H,"trees":trees,"rocks":rocks,"boards":boards,"lost":M.lost,"gridN":gn,"gridE":ge,"grid":all,"standSide":1.0 if M.side_clear(60.0,1.0,HALF+20.0) else -1.0,"airship":def.get("airship","")}
	return d
static func pack(d:Dictionary)->Dictionary: # heights as 16-bit steps, a third of the size
	var q=d.duplicate()
	var g:PackedFloat32Array=d.grid
	var lo=1e9
	var hi=-1e9
	for v in g:
		lo=minf(lo,v)
		hi=maxf(hi,v)
	var n=g.size()
	var b=PackedByteArray()
	b.resize(n*2)
	for i in n:
		var v=roundi((g[i]-lo)/(hi-lo)*65535.0)
		b[i]=v&255
		b[i+n]=v>>8
	q.grid16=b
	q.gmin=lo
	q.gmax=hi
	q.erase("grid")
	return q
