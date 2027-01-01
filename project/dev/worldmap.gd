extends SceneTree
# Natural Earth land outlines (public domain, 1:110m) -> data/world.bin; usage: -s dev/worldmap.gd -- path/to/ne_110m_land.geojson
func _initialize():
	var J=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var out=[]
	var n=0
	for f in J.features:
		var G=f.geometry
		for poly in ([G.coordinates] if G.type=="Polygon" else G.coordinates):
			var p=PackedVector2Array()
			for q in poly[0]: p.append(Vector2(q[0],-q[1]))
			if p[0]==p[-1]: p.remove_at(p.size()-1)
			var top=1e9
			for q in p: top=minf(top,q.y)
			if top>60.0: continue # Antarctica
			var tri=Geometry2D.triangulate_polygon(p)
			out.append([p,tri])
			n+=p.size()
	var f=FileAccess.open("res://data/world.bin",FileAccess.WRITE)
	f.store_var(out)
	f.close()
	print("WORLD ",out.size()," pieces, ",n," points, without triangles: ",out.filter(func(o): return o[1].is_empty()).size())
	quit()
