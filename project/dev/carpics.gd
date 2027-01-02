extends SceneTree
# pictures of every make, to judge the models: godot --path . -s dev/carpics.gd -- FOLDER
func _initialize(): _go()
func _go():
	var out=OS.get_cmdline_user_args()[0]; var vp=SubViewport.new(); vp.size=Vector2i(1200,700); vp.own_world_3d=true; vp.msaa_3d=Viewport.MSAA_4X; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var e=Environment.new(); e.background_mode=Environment.BG_SKY; var sk=Sky.new(); var pm=ProceduralSkyMaterial.new(); pm.ground_bottom_color=Color(.25,.25,.25); pm.ground_horizon_color=Color(.5,.5,.5); sk.sky_material=pm; e.sky=sk; e.tonemap_mode=Environment.TONE_MAPPER_AGX
	var we=WorldEnvironment.new(); we.environment=e; vp.add_child(we); var l=DirectionalLight3D.new(); l.shadow_enabled=true; l.light_energy=1.6; vp.add_child(l); l.look_at_from_position(Vector3(4,6,3),Vector3.ZERO)
	var fl=MeshInstance3D.new(); var pl=PlaneMesh.new(); pl.size=Vector2(40,40); fl.mesh=pl; var fm=StandardMaterial3D.new(); fm.albedo_color=Color(.3,.3,.31); fl.material_override=fm; vp.add_child(fl)
	var cam=Camera3D.new(); cam.fov=34; vp.add_child(cam); cam.current=true
	var cols=["","#e9b923","#b3121f","#2e86c9","#d01c1f","#f2c12e","#1d4a32"]
	for t in range(0,Garage.MODELS.size()):
		var c=Garage.build(t); var p=ShaderMaterial.new(); p.shader=load("res://shaders/paint.gdshader"); p.set_shader_parameter("col",Color(cols[t]) if t>0 else Color.WHITE); if t>0: Garage.dress(c,p); Garage.plates(root,c,"V KES 2")
		vp.add_child(c)
		for v in 3:
			cam.look_at_from_position([Vector3(1.9,1.15,4.6),Vector3(-1.5,1.05,-4.7),Vector3(4.6,1.3,1.6)][v],[Vector3(.1,.5,1.2),Vector3(0,.55,-1.2),Vector3(0,.5,0)][v])
			for k in 6: await process_frame
			vp.get_texture().get_image().save_png("%s/car_%d_%d.png"%[out,t,v])
		c.free()
	quit()
