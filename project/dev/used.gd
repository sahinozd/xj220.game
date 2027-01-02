extends Node
# --used=FROM,TO: loads these circuits and prints every file in assets/ and baked/ that the game really uses
func all(dir:String,out:Array):
	for f in DirAccess.get_files_at(dir): if not f.ends_with(".import") and not f.ends_with(".uid"): out.append(dir+"/"+f)
	for d in DirAccess.get_directories_at(dir): all(dir+"/"+d,out)
func begin(g,list:String):
	var q=list.split(","); var files=[]; all("res://assets",files); all("res://baked",files); var seen={}
	var look=func(): for f in files: if not seen.has(f) and ResourceLoader.has_cached(f): seen[f]=true
	for i in range(int(q[0]),int(q[1])+1): await g.load_circuit(i); look.call(); await g.get_tree().process_frame; look.call()
	for f in seen: print("USED ",f)
	print("USED total ",seen.size()," of ",files.size()); g.bye()
