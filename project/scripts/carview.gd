class_name CarView extends SubViewport
# the car in the workshop, seen from above, the side, the front or the back, with a mark on every part
const VIEWS=["Top","Side","Front","Back"]
# where each part sits in the car: right, up, forward in metres (the engine lies behind the seats)
const AT=[Vector3(0,.75,-.75),Vector3(-.52,.62,-1.05),Vector3(.10,.42,-1.75),Vector3(.72,.34,1.29),Vector3(-.62,.52,1.05),Vector3(.38,.86,.50),Vector3(.86,.36,-1.29),Vector3(-.45,.72,1.75)]
var car:Node3D
var cam:Camera3D
var paint:ShaderMaterial
var view:=0
func setup(g):
	own_world_3d=true
	msaa_3d=Viewport.MSAA_4X
	size=Vector2i(1200,820)
	render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	var e=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("#11151c")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color(.75,.82,.95)
	e.ambient_light_energy=.55
	e.tonemap_mode=Environment.TONE_MAPPER_AGX
	var sk=Sky.new()
	var pm=ProceduralSkyMaterial.new()
	pm.sky_top_color=Color(.75,.78,.84)
	pm.sky_horizon_color=Color(.30,.33,.38)
	pm.ground_bottom_color=Color(.10,.11,.13)
	pm.ground_horizon_color=Color(.25,.27,.30)
	sk.sky_material=pm
	e.sky=sk
	e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	var we=WorldEnvironment.new()
	we.environment=e
	add_child(we)
	car=(load("res://baked/car.scn") as PackedScene).instantiate()
	add_child(car)
	paint=ShaderMaterial.new()
	paint.shader=load("res://shaders/paint.gdshader")
	for q in car.get_children():
		for s in q.mesh.get_surface_count():
			var o:BaseMaterial3D=q.mesh.surface_get_material(s)
			if o.resource_name=="Bootok0021Mtl":
				paint.set_shader_parameter("tex",o.albedo_texture)
				q.set_surface_override_material(s,paint)
			else:
				var u=o.duplicate()
				u.emission_enabled=false
				if o.resource_name.begins_with("Glass"):
					u.albedo_color=Color(.02,.03,.03,.72)
					u.roughness=.04
				elif o.resource_name=="Bootok1Mtl":
					u.roughness=.8
					u.metallic_specular=.12
				q.set_surface_override_material(s,u)
	for p in [[Vector3(4,6,3),2.0],[Vector3(-5,4,-2),1.0],[Vector3(0,3,7),.8],[Vector3(0,3,-7),.8]]:
		var l=DirectionalLight3D.new()
		l.light_energy=p[1]
		add_child(l)
		l.look_at_from_position(p[0],Vector3.ZERO)
	cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	cam.current=true
	turn(0)
func colour(g,seat:int):
	var p=g.PAINTS[g.paint2 if seat==1 else g.paint_idx]
	for q in [["col",Color(p[1])],["metal",p[2]],["rough",p[3]],["coat",p[4]],["flakes",p[5]],["flip",Color(Color(p[6]),p[7]) if p.size()>6 else Color(0,0,0,0)]]: paint.set_shader_parameter(q[0],q[1])
func turn(v:int):
	view=v
	var mid=Vector3(0,.55,0)
	match v:
		0: cam.look_at_from_position(Vector3(0,9,0),Vector3.ZERO,Vector3(-1,0,0)) # nose to the left
		1: cam.look_at_from_position(mid+Vector3(-9,.4,0),mid)
		2: cam.look_at_from_position(mid+Vector3(0,.5,9),mid)
		3: cam.look_at_from_position(mid+Vector3(0,.5,-9),mid)
	cam.size=[3.6,3.6,2.1,2.1][v]
func spot(part:int)->Vector2: # share of the picture
	return cam.unproject_position(AT[part])/Vector2(size)
