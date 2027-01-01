extends SceneTree
# finds the sun in every sky photograph, and the brightness around the horizon
func _initialize():
	for n in DirAccess.get_files_at("res://assets/sky"):
		if not n.ends_with(".hdr"): continue
		var im:=Image.load_from_file(ProjectSettings.globalize_path("res://assets/sky/"+n)); im.convert(Image.FORMAT_RGBF); im.resize(1024,512,Image.INTERPOLATE_BILINEAR); var best=0.0; var at=Vector2i(); var hz=Color(); var ze=Color(); var all=0.0
		for y in 256: for x in 1024:
			var c=im.get_pixel(x,y); var l=(c.r+c.g+c.b)/3; all+=minf(l,20)/262144.0
			if l>best: best=l; at=Vector2i(x,y)
		for x in range(0,1024,16): hz+=im.get_pixel(x,248)/64.0; ze+=im.get_pixel(x,60)/64.0
		print(n," sun u ",snappedf((at.x+.5)/1024,.0001)," high ",snappedf(90-180.0*(at.y+.5)/512,.1)," peak ",snappedf(best,.1)," mean ",snappedf(all,.01)," horizon ",hz," up ",ze)
	quit()
