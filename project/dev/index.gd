extends SceneTree
# the facts the menus need about every circuit, without loading the circuits themselves
func _initialize():
	var out=[]
	for i in 36:
		var d=Track.read("res://data/t%02d.bin"%i); var pts=PackedVector2Array(); for q in range(0,d.N,6): pts.append(Vector2(d.PX[q],d.PZ[q]))
		out.append({"name":d.name,"country":d.country,"note":d.note,"km":d.L/1000.0,"weather":d.env.weather,"temp":int(d.env.temp),"night":d.env.get("night",false),"snow":d.env.get("snow",false),"wet":float(d.env.get("wet",0)),"line":pts})
	var f=FileAccess.open("res://data/index.bin",FileAccess.WRITE); f.store_var(out); f.close(); print(out.size()," ",out[7].name," ",out[7].line.size()); quit()
