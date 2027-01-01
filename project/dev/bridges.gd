extends Node
# --bridges=DIR: pictures of the ends of the bridges on this circuit (--track=N), from the verge where a car can end up
func begin(g,dir:String):
	DirAccess.make_dir_recursive_absolute(dir); g.demo=true; g.start_race(); g.ui.visible=false
	for k in 20: await g.get_tree().process_frame
	g.set_process(false); g.cam_mode=1
	for c in g.cars: c.node.visible=false
	var n=0
	for b in g.T.road.bridges:
		for v in [[-13.0,7.0,26.0],[-9.0,-13.0,-26.0],[30.0,36.0,27.0],[16.0,-11.0,-28.0]]: # metres along, camera aside, looks at aside
			var f=g.T.frame(fposmod(b[0]+v[0],g.T.L)); var o=g.T.frame(fposmod(b[0]+(4.0 if v[0]<10.0 else -3.0),g.T.L))
			if v[0]>20.0: f=g.T.frame(b[0]); o=g.T.frame(b[0]); f.p+=Vector3(f.t.x,0,f.t.z).normalized()*v[0]; f.p.y=g.T.land(f.p.x+f.r.x*v[1],f.p.z+f.r.z*v[1]) # from the field, straight beside the bridge
			g.cam.fov=70; g.cam.global_position=f.p+f.r*v[1]+Vector3.UP*2.2; g.cam.look_at(o.p+o.r*v[2]+Vector3.UP*2.0)
			for k in 8: await g.get_tree().process_frame
			await RenderingServer.frame_post_draw
			g.get_viewport().get_texture().get_image().save_jpg("%s/%02d_%02d.jpg"%[dir,g.selected,n]); n+=1
	print("BRIDGES ",g.selected," ",g.T.d.name," ",g.T.road.bridges.size()); g.bye()
