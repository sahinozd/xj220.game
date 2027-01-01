class_name Track
# The circuit, exactly as exported from the existing game: centre line, heights, curvature and the land around it.
const HALF=7.0; const KERB=1.3; const SHOULDER=8.2; const WALL=13.7; const BARRIER=14.7
var N:int; var L:float; var step:float; var px:PackedFloat32Array; var py:PackedFloat32Array; var pz:PackedFloat32Array; var rx:PackedFloat32Array; var rz:PackedFloat32Array; var k:PackedFloat32Array
var tx:PackedFloat32Array; var ty:PackedFloat32Array; var tz:PackedFloat32Array
var cx:float; var cz:float; var size:float; var grid:PackedFloat32Array; var gn:int; var ge:float; var gs:float; var d:Dictionary
var line_x:PackedFloat32Array; var line_sl:PackedFloat32Array; var line_v:PackedFloat32Array; var line_late:PackedFloat32Array
var bins:={}; var grip:=1.0; var road:={}; var lo:PackedFloat32Array; var hi:PackedFloat32Array # lo..hi: the open part of the road
func _init(index:int,name:=""):
	d=read(name if name!="" else "res://data/t%02d.bin"%index)
	N=d.N; L=d.L; step=d.step; px=d.PX; py=d.PY; pz=d.PZ; rx=d.RX; rz=d.RZ; k=d.K
	cx=d.cx; cz=d.cz; size=d.size; gn=d.gridN; ge=d.gridE; gs=2.0*ge/(gn-1); grip=d.env.get("grip",1.0)
	grid=d.grid; tx.resize(N); ty.resize(N); tz.resize(N)
	for i in N:
		var a=(i-1+N)%N; var b=(i+1)%N; var v=Vector3(px[b]-px[a],py[b]-py[a],pz[b]-pz[a]).normalized(); tx[i]=v.x; ty[i]=v.y; tz[i]=v.z
		for ax in range(-2,3):
			for az in range(-2,3):
				var key=Vector2i(int(floor(px[i]/20.0))+ax,int(floor(pz[i]/20.0))+az)
				if not bins.has(key): bins[key]=PackedInt32Array()
				bins[key].append(i)
	if d.has("line_x"): line_x=d.line_x; line_sl=d.line_sl; line_v=d.line_v
	else: _race_line()
	_late()
	road=Roadside.read(index if name=="" else -1,self); Roadside.limits(self,road)
func open(s:float,ahead:float)->Vector2: # the narrowest place between here and there
	var a=-HALF; var b=HALF
	if road.closed.is_empty(): return Vector2(a,b)
	var q=int(fposmod(s,L)/step)
	for i in range(0,int(ahead/step)+1,2): a=maxf(a,lo[(q+i)%N]); b=minf(b,hi[(q+i)%N])
	return Vector2(a,b)
static func read(path:String)->Dictionary:
	var f=FileAccess.open_compressed(path,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	var q:Dictionary=f.get_var()
	if q.has("grid16"): # heights are stored as 16-bit steps between the lowest and highest point
		var b:PackedByteArray=q.grid16
		var n:int=q.gridN*q.gridN
		var g=PackedFloat32Array(); g.resize(n)
		var lo:float=q.gmin; var sc:float=(q.gmax-q.gmin)/65535.0
		for i in n: g[i]=lo+sc*(b[i]|(b[i+n]<<8))
		q.grid=g; q.erase("grid16")
	return q
func wrap(s:float)->float: return fposmod(s,L)
func lerp_at(A:PackedFloat32Array,s:float)->float:
	var f=fposmod(s,L)/step; var i=mini(N-1,int(f)); var a=f-i; return A[i]+(A[(i+1)%N]-A[i])*a
func k_at(s:float)->float: return k[mini(N-1,int(fposmod(s,L)/step))]
func frame(s:float)->Dictionary:
	var f=fposmod(s,L)/step; var i=mini(N-1,int(f)); var j=(i+1)%N; var a=f-i
	var t=Vector3(lerpf(tx[i],tx[j],a),lerpf(ty[i],ty[j],a),lerpf(tz[i],tz[j],a)).normalized(); var r=Vector3(lerpf(rx[i],rx[j],a),0,lerpf(rz[i],rz[j],a)).normalized()
	return {"p":Vector3(lerpf(px[i],px[j],a),lerpf(py[i],py[j],a),lerpf(pz[i],pz[j],a)),"t":t,"r":r,"i":i}
func near(x:float,z:float)->float: # metres to the centre line (60 when further than ~40)
	var b=bins.get(Vector2i(int(floor(x/20.0)),int(floor(z/20.0)))); if b==null: return 60.0
	var m=1e9
	for i in b: m=minf(m,(px[i]-x)*(px[i]-x)+(pz[i]-z)*(pz[i]-z))
	return sqrt(m)
func land(x:float,z:float)->float: # the original terrain
	var u=clampf((x-cx+ge)/gs,0,gn-1.001); var v=clampf((z-cz+ge)/gs,0,gn-1.001); var i=int(u); var j=int(v); var a=u-i; var b=v-j; var o=j*gn+i
	return lerpf(lerpf(grid[o],grid[o+1],a),lerpf(grid[o+gn],grid[o+gn+1],a),b)
static func sm(a:float,b:float,x:float)->float: return smoothstep(a,b,x)
func bump(x:float,z:float)->float: return 0.05*sin(x*0.9+z*0.31)*sin(z*0.77-x*0.2)+0.035*sin(x*2.3+1.0)*sin(z*2.0)
func side_y(i:int,off:float)->float: # ground height beside the road, off = metres from the centre line
	var a=absf(off); var y=py[i]; var x=px[i]+rx[i]*off; var z=pz[i]+rz[i]*off
	if a<=HALF+KERB: return y-0.05*maxf(0,(a-HALF)/KERB)
	var h=y-0.05-0.40*sm(HALF+KERB,15.2,a)-0.15*sm(15.2,17.0,a)
	h=lerpf(h,land(x,z),sm(16.0,24.0,a)); return h+bump(x,z)*sm(8.6,10.5,a)*(1.0-sm(20.0,24.0,a))
func ground(x:float,z:float)->float: return land(x,z)
func _late(): # the same line for who dares to brake late
	var v=PackedFloat32Array(); v.resize(N); var brk=28.0*(0.55+0.45*grip)*0.86
	for i in N: var A=0.3*absf(k[i])+1e-6; var q=line_sl[i]*signf(k[i]); v[i]=minf(130,(-q+sqrt(q*q+4*A*14.2*grip))/(2*A))
	for i in range(2*N-1,-1,-1): var a=i%N; v[a]=minf(v[a],sqrt(v[(i+1)%N]*v[(i+1)%N]+2*brk*step))
	line_late=v
func _race_line():
	var x=PackedFloat32Array(); x.resize(N); var lim=HALF-1.7
	for h in [24,16,10,6,3]:
		for it in 90:
			for q in N:
				var i=(N-1-q) if it&1 else q; var a=(i-h+N)%N; var b=(i+h)%N; var c=(i-2*h+2*N)%N; var e=(i+2*h)%N
				var mx=(4*(px[a]+rx[a]*x[a]+px[b]+rx[b]*x[b])-(px[c]+rx[c]*x[c])-(px[e]+rx[e]*x[e]))/6.0; var mz=(4*(pz[a]+rz[a]*x[a]+pz[b]+rz[b]*x[b])-(pz[c]+rz[c]*x[c])-(pz[e]+rz[e]*x[e]))/6.0
				x[i]+=(clampf((mx-px[i])*rx[i]+(mz-pz[i])*rz[i],-lim,lim)-x[i])*0.5
	for p in 3:
		var o=x.duplicate()
		for i in N:
			var s=0.0
			for q in range(-4,5): s+=o[(i+q+N)%N]
			x[i]=s/9.0
	var sl=PackedFloat32Array(); sl.resize(N); var v=PackedFloat32Array(); v.resize(N); var brk=28.0*(0.55+0.45*grip)*0.62
	for i in N:
		sl[i]=(x[(i+1)%N]-x[(i-1+N)%N])/(2*step); var A=0.3*absf(k[i])+1e-6; var q=sl[i]*signf(k[i]); v[i]=minf(130,(-q+sqrt(q*q+4*A*14.2*grip))/(2*A))
	for i in range(2*N-1,-1,-1): var a=i%N; v[a]=minf(v[a],sqrt(v[(i+1)%N]*v[(i+1)%N]+2*brk*step))
	line_x=x; line_sl=sl; line_v=v
# the patchwork of fields, same cells as in the existing game, drawn once into a small map (r tone, g dry crop, b ploughed)
static func h2(a:int,b:int)->float:
	var h=(a*374761393+b*668265263)&0xffffffff
	h=((h^(h>>13))*1274126177)&0xffffffff
	return float(h^(h>>16))/4294967296.0
# r tone, g dry crop, b ploughed, a distance to the edge of the field (0..25 m)
func field_map(S:int)->Image:
	var cache={}
	var ca=cos(.37)
	var sa=sin(.37)
	for cu in range(-24,28):
		for cv in range(-24,28):
			var h=h2(cu,cv)
			cache[Vector2i(cu,cv)]=Vector3(cu+.15+.7*h,cv+.15+.7*h2(cv+17,cu-9),h)
	var rows=[]
	rows.resize(S)
	var job=func(y:int):
		var row=PackedByteArray()
		row.resize(S*4)
		var last=Vector2i(9999,9999)
		var near9=[]
		for x in S:
			var wx=cx-ge+(x+.5)*2*ge/S
			var wz=cz-ge+(y+.5)*2*ge/S
			var u=(wx*ca-wz*sa)/105.0
			var v=(wx*sa+wz*ca)/105.0
			var c0=Vector2i(floori(u),floori(v))
			if c0!=last:
				last=c0
				near9=[]
				for a in range(-1,2):
					for b in range(-1,2):
						var c=cache.get(c0+Vector2i(a,b))
						if c!=null: near9.append(c)
			var d1=1e9
			var d2=1e9
			var id=0.0
			for c in near9:
				var dd=(u-c.x)*(u-c.x)+(v-c.y)*(v-c.y)
				if dd<d1:
					d2=d1
					d1=dd
					id=c.z
				elif dd<d2: d2=dd
			row[x*4]=int(id*255)
			row[x*4+1]=255 if id>.64 and id<.78 else 0
			row[x*4+2]=255 if id>.91 else 0
			row[x*4+3]=int(clampf((sqrt(d2)-sqrt(d1))*52.0/25.0,0.0,1.0)*255)
		rows[y]=row
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(job,S))
	var all=PackedByteArray()
	for r in rows: all.append_array(r)
	return Image.create_from_data(S,S,false,Image.FORMAT_RGBA8,all)
# r ground height, g metres to the centre line; only filled within 32 m of the road (g is 60 elsewhere, below zero where a building stands)
const NEAR_S=1536
var nx0:float; var nz0:float; var nsize:float
func near_map(spots:Array)->Image:
	var x1=-1e9
	var z1=-1e9
	nx0=1e9
	nz0=1e9
	for i in N:
		nx0=minf(nx0,px[i]); x1=maxf(x1,px[i]); nz0=minf(nz0,pz[i]); z1=maxf(z1,pz[i])
	nx0-=45.0; nz0-=45.0
	nsize=maxf(x1-nx0,z1-nz0)+45.0
	var S=NEAR_S
	var q=nsize/S
	var data=PackedFloat32Array()
	data.resize(S*S*2)
	for i in range(1,S*S*2,2): data[i]=60.0
	const B=16 # blocks of texels, each looks only at the pieces of road that can be nearest
	var nb=S/B
	var parts=[]
	parts.resize(nb*nb)
	var job=func(id:int):
		var bx=(id%nb)*B
		var bz=(id/nb)*B
		var mx=nx0+(bx+B*.5)*q
		var mz=nz0+(bz+B*.5)*q
		var half=B*q*.7072
		var b=bins.get(Vector2i(int(floor(mx/20.0)),int(floor(mz/20.0))))
		if b==null: return
		var m=1e9
		for i in b: m=minf(m,(px[i]-mx)*(px[i]-mx)+(pz[i]-mz)*(pz[i]-mz))
		m=sqrt(m)
		if m>32.0+half: return
		var c=PackedInt32Array()
		var lim=(m+2.0*half+1.6)*(m+2.0*half+1.6)
		for i in b: if (px[i]-mx)*(px[i]-mx)+(pz[i]-mz)*(pz[i]-mz)<=lim: c.append(i)
		var out=PackedFloat32Array()
		out.resize(B*B*2)
		for y in B:
			for x in B:
				var wx=nx0+(bx+x+.5)*q
				var wz=nz0+(bz+y+.5)*q
				var best=1e9
				var bi=0
				for i in c:
					var dd=(px[i]-wx)*(px[i]-wx)+(pz[i]-wz)*(pz[i]-wz)
					if dd<best:
						best=dd
						bi=i
				var off=(wx-px[bi])*rx[bi]+(wz-pz[bi])*rz[bi]
				var al=(wx-px[bi])*tx[bi]+(wz-pz[bi])*tz[bi]
				var o=(y*B+x)*2
				out[o]=side_y(bi,off)+al*ty[bi]*(1.0-sm(16.0,24.0,absf(off)))
				out[o+1]=sqrt(best)
		parts[id]=out
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(job,nb*nb))
	for id in nb*nb:
		if parts[id]==null: continue
		var bx=(id%nb)*B
		var bz=(id/nb)*B
		for y in B:
			for x in B*2: data[((bz+y)*S+bx)*2+x]=parts[id][y*B*2+x]
	for s in spots: # [middle, half width, half depth, angle]: no grass inside buildings
		var c=cos(s[3])
		var sn=sin(s[3])
		var r=Vector2(s[1],s[2]).length()+1.0
		for y in range(maxi(0,int((s[0].z-r-nz0)/q)),mini(S,int((s[0].z+r-nz0)/q)+1)):
			for x in range(maxi(0,int((s[0].x-r-nx0)/q)),mini(S,int((s[0].x+r-nx0)/q)+1)):
				var dx=nx0+(x+.5)*q-s[0].x
				var dz=nz0+(y+.5)*q-s[0].z
				if absf(dx*c-dz*sn)<s[1] and absf(dx*sn+dz*c)<s[2]:
					var o=(y*S+x)*2
					if data[o+1]>=59.0: data[o]=land(dx+s[0].x,dz+s[0].z)
					data[o+1]=-9.0
	var im=Image.create_from_data(S,S,false,Image.FORMAT_RGF,data.to_byte_array())
	im.convert(Image.FORMAT_RGH)
	return im
# r: shadow that trees throw along the sun (for beyond the reach of real shadows), g: how deep in the woods a spot lies
const SHADE_S=2048
func shade_map(trees:Array,to_sun:Vector3)->Image: # trees: PackedVector3Array x, z, radius of the crown + matching heights
	var S=SHADE_S
	var q=2.0*ge/S
	var a=PackedByteArray()
	a.resize(S*S*2)
	var dir=Vector2(-to_sun.x,-to_sun.z)/maxf(0.35,to_sun.y)
	for e in trees:
		var gx=(e.x-cx+ge)/q
		var gz=(e.z-cz+ge)/q
		if gx<8 or gz<8 or gx>S-9 or gz>S-9: continue
		var r=e.y/q # crown radius in texels
		# the shadow: a soft spot, thrown half a tree height along the sun
		var sx=gx+dir.x*e.y*1.5/q
		var sz=gz+dir.y*e.y*1.5/q
		var R=int(ceil(r+1))
		for y in range(maxi(0,int(sz)-R),mini(S,int(sz)+R+1)):
			for x in range(maxi(0,int(sx)-R),mini(S,int(sx)+R+1)):
				var v=int(255.0*clampf(1.15-sqrt((x+.5-sx)*(x+.5-sx)+(y+.5-sz)*(y+.5-sz))/r,0.0,0.85))
				var o=(y*S+x)*2
				if v>a[o]: a[o]=v
		for y in range(maxi(0,int(gz)-3),mini(S,int(gz)+4)):
			for x in range(maxi(0,int(gx)-3),mini(S,int(gx)+4)):
				var v=int(190.0*maxf(0.0,1.0-sqrt((x+.5-gx)*(x+.5-gx)+(y+.5-gz)*(y+.5-gz))/3.6))
				var o=(y*S+x)*2+1
				a[o]=mini(255,a[o]+v/2)
	var im=Image.create_from_data(S,S,false,Image.FORMAT_RG8,a)
	im.generate_mipmaps()
	return im
