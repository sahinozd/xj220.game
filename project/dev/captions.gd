extends SceneTree
# draws the captions of the film as transparent pictures: -s dev/captions.gd -- LIST OUT_DIR WIDTH HEIGHT
func _initialize(): _go()
func label(p,text:String,font:String,size:int,col:Color,y:float,mid:bool,W:float,x:float):
	var l=Label.new(); var s=LabelSettings.new(); s.font=load("res://assets/fonts/%s.woff2"%font); s.font_size=size; s.font_color=col; s.outline_size=int(size*.10); s.outline_color=Color(0,0,0,.45); s.shadow_size=int(size*.25); s.shadow_color=Color(0,0,0,.35); s.shadow_offset=Vector2(0,size*.06)
	l.label_settings=s; l.text=text; l.position=Vector2(0.0 if mid else x,y); l.size=Vector2(W,size*1.3); l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if mid else HORIZONTAL_ALIGNMENT_LEFT; p.add_child(l)
func _go():
	var a=OS.get_cmdline_user_args(); var W=float(a[2]); var H=float(a[3]); var tall=H>W
	var jobs=[]; var k=0
	for line in FileAccess.get_file_as_string(a[0]).split("\n",false):
		k+=1; var q=line.split(" ",true,2)[2].split("|"); jobs.append(["cap%d"%k,q[0],q[1] if q.size()>1 else ""])
	for n in 4: jobs.append(["end%d"%(n+1),"",""])
	for j in jobs:
		var v=SubViewport.new(); v.size=Vector2i(int(W),int(H)); v.transparent_bg=true; v.render_target_update_mode=SubViewport.UPDATE_ALWAYS; root.add_child(v)
		var gold=Color("#f0b84e"); var big=(112 if j[1].length()<17 else 96) if tall else 104; var sm=60 if tall else 52
		if j[0].begins_with("cap"):
			var hud=j[0] in ["cap7","cap8","cap10"]; var mid=tall or hud; var y=(1270.0 if tall else 790.0) if not hud else (560.0 if tall else 215.0); var two=j[2].length()>0 and j[0] in ["cap4","cap5","cap6"]
			if not mid:
				var bar=ColorRect.new(); bar.color=gold; bar.position=Vector2(96,y+14); bar.size=Vector2(8,(230 if two else (200 if j[2]!="" else 112))); v.add_child(bar)
			label(v,j[1],"ChakraPetch-700",big,Color.WHITE,y,mid,W,128)
			if j[2]!="": label(v,j[2],"ChakraPetch-700" if two else "ChakraPetch-600",big if two else sm,Color.WHITE if two else gold,y+big*(1.08 if two else 1.2),mid,W,128)
		else:
			var c=H*.5-250.0
			if j[0]=="end1":
				label(v,"XJ 220","ChakraPetch-700",270 if tall else 250,Color.WHITE,c-60,true,W,0); label(v,"R A C I N G","ChakraPetch-700",80,gold,c+235,true,W,0)
			if j[0]=="end2": label(v,"Free for Windows","ChakraPetch-600",72,Color.WHITE,c+370,true,W,0)
			if j[0]=="end3": label(v,"github.com/sahinozd/xj220.game","ChakraPetch-600",54 if tall else 58,gold,c+475,true,W,0)
			if j[0]=="end4": label(v,"Unofficial fan project, not connected to Jaguar","Barlow-500",32,Color(1,1,1,.8),H-(430.0 if tall else 90.0),true,W,0)
		for n in 4: await process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png("%s/%s.png"%[a[1],j[0]]); v.queue_free()
	quit()
