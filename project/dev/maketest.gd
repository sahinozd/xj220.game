extends SceneTree
# makes circuits 2, 5, 11 and 23 again with the generator and compares them with the stored ones
func _initialize():
	var J=JSON.parse_string(FileAccess.get_file_as_string("res://../tools/original-tracks.json"))
	for i in [1,4,10,16,20,23]:
		var d=Track.read("res://data/t%02d.bin"%i)
		var segs=null
		for t in J.tracks:
			if t.country==d.country and int(t.track)==i%3+1: segs=t.segs
		var t0=Time.get_ticks_msec()
		var m=Maker.make({"name":d.name,"country":d.country,"note":d.note,"env":d.env,"segs":segs})
		var worst=0.0
		if m.N==d.N:
			for q in d.N: worst=maxf(worst,Vector3(m.PX[q]-d.PX[q],m.PY[q]-d.PY[q],m.PZ[q]-d.PZ[q]).length()+absf(m.K[q]-d.K[q])*100)
		var land=0.0
		var g=d.grid
		var bad=0
		for q in g.size():
			land=maxf(land,absf(g[q]-m.grid[q]))
			if absf(g[q]-m.grid[q])>.05: bad+=1
		print("MAKE %d %s: %d ms, points %d/%d, course off by %.4f m, land off by %.3f m (%d of %d), houses %d/%d, trees %d/%d, rocks %d/%d, boards %d/%d, stand %s/%s, sea %.3f/%.3f"%[i,d.name,Time.get_ticks_msec()-t0,m.N,d.N,worst,land,bad,g.size(),m.houses.size(),d.houses.size(),m.trees.size(),d.trees.size(),m.rocks.size(),d.rocks.size(),m.boards.size(),d.boards.size(),m.standSide,d.standSide,m.seaY,d.seaY])
		print("   last tree ",m.trees[-1]," / ",d.trees[-1],"  last house ",Vector3(m.houses[-1].x,m.houses[-1].y,m.houses[-1].z)," / ",Vector3(d.houses[-1].x,d.houses[-1].y,d.houses[-1].z)," board ",m.boards[-1].r," / ",d.boards[-1].r)
	quit()
