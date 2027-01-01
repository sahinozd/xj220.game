extends SceneTree
# exported circuits (json) -> data/tNN.bin; nothing is changed except that heights of the land are rounded to about 5 mm
func _initialize():
	var a=OS.get_cmdline_user_args(); var dir=a[0]
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i): one(dir,i),24)); quit()
func one(dir:String,i:int):
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("%s/%d.json"%[dir,i]))
	for k in ["PX","PY","PZ","RX","RZ","K"]: d[k]=PackedFloat32Array(d[k])
	d.N=int(d.N); d.gridN=int(d.gridN)
	var g=PackedFloat32Array(d.grid); var lo=1e9; var hi=-1e9
	for v in g: lo=minf(lo,v); hi=maxf(hi,v)
	var n=g.size(); var b=PackedByteArray(); b.resize(n*2)
	for q in n: var v=roundi((g[q]-lo)/(hi-lo)*65535.0); b[q]=v&255; b[q+n]=v>>8
	d.grid16=b; d.gmin=lo; d.gmax=hi; d.erase("grid")
	var path="res://data/t%02d.bin"%i
	var save=func(): var f=FileAccess.open_compressed(path,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD); f.store_var(d); f.close()
	save.call()
	var T=Track.new(i); d.line_x=T.line_x; d.line_sl=T.line_sl; d.line_v=T.line_v; save.call()
	print(i," ",d.name," trees ",d.trees.size()," line ",T.line_x.size()," heights ",snappedf(lo,.1)," to ",snappedf(hi,.1))
