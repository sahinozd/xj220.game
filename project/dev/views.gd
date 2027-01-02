extends Node
# --views=DIR: always the same still pictures of a circuit (--track=N): the road close up and the houses nearest to it. For comparing graphics before and after a change.
func begin(g,dir:String):
	DirAccess.make_dir_recursive_absolute(dir); g.demo=true; g.start_race(); g.ui.visible=false; g.fixed_scale=true; g.get_viewport().scaling_3d_scale=1.0
	for k in 20: await g.get_tree().process_frame
	g.set_process(false); g.cam_mode=1; for c in g.cars: c.node.visible=false
	Engine.time_scale=0.0; var T=g.T; var V=[]
	for s in [90.0,T.L*.4]: var f=T.frame(s); V.append([f.p+f.r*1.0+Vector3.UP*1.0,f.p+f.t*9.0+Vector3.UP*.1,60.0,0.0])
	var H=g.world.house_spots.filter(func(h): return h[2].y>1.5).map(func(h):
		var best=1e9; var at=0
		for q in T.N: var d=Vector2(T.px[q]-h[0].x,T.pz[q]-h[0].z).length(); if d<best: best=d; at=q
		return [best,at,h[0]+Vector3.UP*h[2].y*.5])
	H.sort_custom(func(a,b): return a[0]<b[0])
	for h in H.slice(0,4): V.append([Vector3(T.px[h[1]],T.py[h[1]]+1.6,T.pz[h[1]]),h[2],34.0,h[0]])
	var n=0
	for v in V:
		g.cam.fov=v[2]; g.cam.global_position=v[0]; g.cam.look_at(v[1])
		for k in 25: await g.get_tree().process_frame
		await RenderingServer.frame_post_draw
		g.get_viewport().get_texture().get_image().save_png("%s/%02d_%d.png"%[dir,g.selected,n]); print("VIEW %02d_%d house at %.0f m"%[g.selected,n,v[3]]); n+=1
	g.bye()
