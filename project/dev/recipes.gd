extends SceneTree
# the road sections of all 36 circuits for the track editor -> data/sections.bin; England 1 is not on the disks, so its sections are measured
func _initialize():
	var J=JSON.parse_string(FileAccess.get_file_as_string("res://../tools/original-tracks.json"))
	var out=[]
	for i in 36:
		var d=Track.read("res://data/t%02d.bin"%i)
		var segs=[]
		for t in J.tracks: if t.country==d.country and int(t.track)==i%3+1:
			for s in t.segs: segs.append([int(s[0]),int(s[1])])
		if segs.is_empty(): segs=measure(d)
		var w=Maker.walk(segs)
		var e=w[segs.size()]
		print("%d %s %s: %d sections, end %.0f %.0f height %.1f turn %.1f"%[i,d.country,d.name,segs.size(),e[0],e[2],e[1],e[3]/TAU*64])
		out.append({"segs":segs,"env":d.env,"name":d.name,"country":d.country,"note":d.note})
	var f=FileAccess.open("res://data/sections.bin",FileAccess.WRITE)
	f.store_var(out)
	f.close()
	quit()
func measure(d)->Array:
	var n=roundi(d.L/20.0)
	var head=[]
	var ys=[]
	for q in n+1:
		var i=int(float(q)/n*d.N)%int(d.N)
		var a=(i-1+d.N)%d.N
		var b=(i+1)%d.N
		head.append(atan2(d.PX[b]-d.PX[a],-(d.PZ[b]-d.PZ[a])))
		ys.append(d.PY[i])
	var segs=[]
	var h=0.0
	var ha=0.0
	var ya=0.0
	for q in n:
		h+=wrapf(head[q+1]-head[q],-PI,PI)
		var t=roundi((h-ha)/TAU*64.0)
		ha+=t*TAU/64.0
		var g=roundi((ys[q+1]-ys[0]-ya)/.9)
		ya+=g*.9
		segs.append([t,g])
	return segs
