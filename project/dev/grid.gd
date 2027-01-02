extends Node
# --grid=DIR: the makes on the road, from behind, beside, in front and from the cockpit side
func begin(g,dir:String):
	for k in 60: await g.get_tree().process_frame
	g.demo=true; g.start_race(); g.mode="race"; g.ui.visible=false
	var order=[1,4,5,9,15,8,12,2,6,10]
	for i in order.size(): var c=g.cars[order[i]]; c.prog=120.0+i*7.5; c.x=-2.6 if i%2 else 2.6; c.v=30.0
	g.cars[0].prog=60.0; g.set_process(false); for c in g.cars: c.brake=c.id%2==0
	g.place_cars(.016); g.update_camera(.016)
	for c in g.cars: if not (c.id in order): c.node.visible=false
	for q in [[116.5,0.0,1.5,142.0],[150.5,-1.2,1.2,165.0],[142.0,.4,1.2,128.0],[164.0,.4,1.2,150.0]]:
		var a=g.T.frame(q[0]); var b=g.T.frame(q[3]); g.cam.fov=46; g.cam.look_at_from_position(a.p+a.r*q[1]+Vector3(0,q[2],0),b.p+Vector3(0,.5,0))
		for k in 14: await g.get_tree().process_frame
		await RenderingServer.frame_post_draw; g.get_viewport().get_texture().get_image().save_jpg(dir+"/g%03d.jpg"%q[0],.93)
	g.bye()
