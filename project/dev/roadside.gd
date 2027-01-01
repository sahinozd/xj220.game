extends SceneTree
# bridges, corner signs and closed lanes of all circuits, where the original game had them -> data/road.bin
# codes from the track editor inside the original: kind 4 = BRIDGE (left 2) or MOVELANE BRIDGE (left 20);
# left or right object 1 = CHEVRONS, 21 = BOLLARDS START, 22 = BOLLARDS MID, 23 = BOLLARDS END
const EXTRA={ # our own places: England 1 is not on the disks, and two circuits warn of closed lanes that are not in their data
	"England1":{"bridges":[[26,false],[61,true]],"closed":[[63,68]]},
	"Germany2":{"bridges":[],"closed":[[20,27],[58,63]]},
	"France2":{"bridges":[],"closed":[[26,32],[54,59]]}}
func _initialize():
	var J=JSON.parse_string(FileAccess.get_file_as_string("res://../tools/original-tracks.json"))
	var S=FileAccess.open("res://data/sections.bin",FileAccess.READ).get_var()
	var out=[]
	for i in 36:
		var T=Track.new(i); var name=String(T.d.country)+str(i%3+1); var segs=[]; var R={"bridges":[],"corners":[],"closed":[]}
		for t in J.tracks: if t.country==T.d.country and int(t.track)==i%3+1: segs=t.segs
		if segs.is_empty(): for q in S[i].segs: segs.append([q[0],q[1],0,1 if q[0]>1 else 0,1 if q[0]<-1 else 0,0])
		var n=segs.size(); var m=T.L/n; var agree=0; var bends=0; var run=-1
		for q in n:
			var s=segs[q]; var at=(q+.5)*m
			if absi(int(s[0]))>1: bends+=1; if signf(T.k_at(at))==signf(float(s[0])): agree+=1
			if int(s[2])==4: R.bridges.append([at,int(s[3])==20])
			elif int(s[2]) in [0,17,22,31]: # open country, marsh and rocks
				if int(s[3])==1: R.corners.append([at,-1.0])
				if int(s[4])==1: R.corners.append([at,1.0])
			if int(s[4])==21 and run<0: run=q
			elif run>=0 and not int(s[4]) in [21,22,23]: run=-1
			if run>=0 and int(s[4])==23 and (q+1>=n or int(segs[q+1][4])!=23): R.closed.append([run*m,(q+1)*m,1.0]); run=-1
			if int(s[3])==21 and q+2<n and int(segs[q+1][3])==22 and int(segs[q+2][3])==23: R.closed.append([q*m,(q+3)*m,-1.0])
		if EXTRA.has(name):
			for b in EXTRA[name].bridges: R.bridges.append([(b[0]+.5)*m,b[1]])
			for c in EXTRA[name].closed: R.closed.append([c[0]*m,(c[1]+1)*m,1.0])
		# a bridge straight before closed lanes announces them; two bridges on top of each other become one
		var B=[]
		for b in R.bridges: if B.is_empty() or b[0]-B[-1][0]>45.0: B.append(b)
		R.bridges=B
		print("%2d %-12s %-20s %.1f m a section, bends agree %d/%d, bridges %s, corner signs %d, closed %s"%[i,name,T.d.name,m,agree,bends,B.map(func(b): return int(b[0])),R.corners.size(),R.closed.map(func(c): return "%d-%d%s"%[c[0],c[1],"R" if c[2]>0 else "L"])])
		out.append(R)
	var f=FileAccess.open("res://data/road.bin",FileAccess.WRITE); f.store_var(out); f.close(); quit()
