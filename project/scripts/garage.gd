class_name Garage
# which car each team drives, and how a car model gets its paint, glass and lamps
const MODELS=["res://baked/car.scn","res://baked/cars/corvette.scn","res://baked/cars/porsche.scn","res://baked/cars/bugatti.scn","res://baked/cars/ferrari.scn","res://baked/cars/countach.scn","res://baked/cars/aston.scn"]
static var open:Shader # the body seen from both sides: no daylight through the gaps between the panels
static func build(team:int)->Node3D: return (load(MODELS[team]) as PackedScene).instantiate()
# the models made by dev/cars.gd; returns the brake-light material
static func dress(m:Node3D,paint:ShaderMaterial)->Material:
	if open==null:
		open=Shader.new()
		open.code=paint.shader.code.replace("specular_schlick_ggx;","specular_schlick_ggx,cull_disabled;").replace("void fragment(){","void fragment(){ bool inside=!FRONT_FACING;").replace("CLEARCOAT*=1.0-own; }","CLEARCOAT*=1.0-own; }\n\tif(inside){ ALBEDO=vec3(0.006); METALLIC=0.0; ROUGHNESS=1.0; CLEARCOAT=0.0; SPECULAR=0.0; }")
	paint.shader=open
	var own={} # one copy of each material per car, shared by its parts
	for q in m.get_children():
		for s in q.mesh.get_surface_count():
			var o:Material=q.mesh.surface_get_material(s)
			var nm=o.resource_name
			if nm=="Paint" or nm=="Key":
				if nm=="Key":
					paint.set_shader_parameter("tex",o.albedo_texture)
					paint.set_shader_parameter("keyed",1.0)
				q.set_surface_override_material(s,paint)
				continue
			if nm!="Tail": continue # the rest is the same on every car of this make
			if not own.has(o):
				var u=o.duplicate()
				if u is StandardMaterial3D:
					u.emission_enabled=true
					u.emission=Color(1,.16,.08)
					u.emission_energy_multiplier=.5
					if o.albedo_texture:
						u.emission_texture=o.albedo_texture
						u.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
				own[o]=u
			q.set_surface_override_material(s,own[o])
	return own.values()[0]
static func burn(m:Material,e:float): # how brightly a lamp burns
	if m is ShaderMaterial: m.set_shader_parameter("on",e)
	else: (m as StandardMaterial3D).emission_energy_multiplier=e
static func headlamps(m:Node3D,on:bool):
	var b=m.get_node_or_null("Body")
	if b==null or not m.has_meta("front"): return
	for s in b.mesh.get_surface_count():
		var o=b.mesh.surface_get_material(s)
		if o.resource_name=="Head" and o is ShaderMaterial: o.set_shader_parameter("on",3.0 if on else .12)
# number plates with the driver's own letters; returns them, so that they fade together with the car
static func plates(g,m:Node3D,text:String)->Array:
	var out=[]
	var list=m.get_meta("plates",[])
	if list.is_empty(): return out
	var vp=SubViewport.new()
	vp.size=Vector2i(416,96)
	vp.disable_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	g.add_child(vp)
	var edge=ColorRect.new()
	edge.color=Color(.03,.03,.03)
	edge.size=vp.size
	vp.add_child(edge)
	var c=ColorRect.new()
	c.color=Color(.84,.84,.80)
	c.position=Vector2(5,5)
	c.size=Vector2(406,86)
	vp.add_child(c)
	var l=Label.new()
	l.text=text
	l.size=vp.size
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",load("res://assets/fonts/ChakraPetch-700.woff2"))
	l.add_theme_font_size_override("font_size",72)
	l.add_theme_color_override("font_color",Color(.03,.03,.035))
	vp.add_child(l)
	var mt=StandardMaterial3D.new()
	mt.albedo_texture=vp.get_texture()
	mt.roughness=.45
	for p in list:
		var q=MeshInstance3D.new()
		var qm=QuadMesh.new()
		qm.size=Vector2(.42,.097)
		q.mesh=qm
		q.material_override=mt
		q.position=p[0]
		q.basis=Basis(Vector3.UP,0.0 if p[1]>0 else PI)*Basis(Vector3.RIGHT,p[2])
		q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.get_node("Body").add_child(q)
		out.append(q)
	return out
