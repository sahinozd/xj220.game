extends SceneTree
# close-up pictures of people in every movement, to judge their poses: -s dev/poses.gd -- OUTDIR MOVE PERSON...
func _initialize(): _go()
func _go():
	var a=OS.get_cmdline_user_args(); var mv=int(a[1]); var who=a.slice(2)
	root.size=Vector2i(1900,1000); root.position=Vector2i(3858,54)
	var sh=Shader.new(); sh.code=FileAccess.get_file_as_string("res://shaders/people.gdshader").replace("fract(TIME*speed/len+INSTANCE_CUSTOM.r)","INSTANCE_CUSTOM.r")
	var n=Node3D.new(); root.add_child(n)
	var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=Environment.BG_COLOR; e.environment.background_color=Color(.45,.5,.55); e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color=Color.WHITE; e.environment.ambient_light_energy=.5; n.add_child(e)
	var l=DirectionalLight3D.new(); l.rotation=Vector3(-.7,.6,0); l.shadow_enabled=true; n.add_child(l)
	var c=Camera3D.new(); n.add_child(c); c.projection=Camera3D.PROJECTION_ORTHOGONAL; c.size=2.5*who.size(); c.position=Vector3(0,1.15+1.25*(who.size()-1),8); c.current=true
	for w in who.size():
		for k in 8:
			var me:Mesh=load("res://baked/people/%s.res"%who[w]).duplicate()
			for s in me.get_surface_count():
				var m=me.surface_get_material(s).duplicate(); m.shader=sh; me.surface_set_material(s,m)
			var mm=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_custom_data=true; mm.mesh=me; mm.instance_count=1
			mm.set_instance_transform(0,Transform3D()); mm.set_instance_custom_data(0,Color(float(k/2 if k<8 else 0)*2.0/16.0+.001,mv*.25,0,.5))
			var i=MultiMeshInstance3D.new(); i.multimesh=mm; i.position=Vector3((k-3.5)*.58*who.size(),w*2.5,0); i.rotation.y=.9 if k%2 else 0.0; n.add_child(i)
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/m%d.png"%[a[0],mv]); quit()
