class_name CarFx extends Node3D
# what a car gives off: turbo flames, headlights at night, glowing lamps in bad weather, spray, dust and tyre smoke
var car; var game; var flames:=[]; var power:=0.0; var spray:GPUParticles3D; var pm:ParticleProcessMaterial; var glow:=[]; var beam:SpotLight3D; var flash:OmniLight3D; var kind:=""; var nose:=2.3; var gm:StandardMaterial3D
static var puff:Texture2D; static var flare:Texture2D; static var cone:ArrayMesh
static func soft(n:int,pw:float,cloudy:bool)->ImageTexture:
	var im=Image.create(n,n,false,Image.FORMAT_RGBA8)
	var fn=FastNoiseLite.new()
	fn.frequency=0.045
	fn.fractal_octaves=4
	for y in n:
		for x in n:
			var r=Vector2((x+.5)/n*2-1,(y+.5)/n*2-1).length()
			var a=pow(clampf(1.0-r,0,1),pw)
			if cloudy: a*=clampf(.62+fn.get_noise_2d(x*64.0/n,y*64.0/n)*1.2,0,1)
			im.set_pixel(x,y,Color(1,1,1,a))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
static func jet()->ArrayMesh: # an open cone pointing backwards, v runs along it
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var u=PackedVector2Array()
	var ix=PackedInt32Array()
	for i in 13:
		var t=i/12.0
		var r=.050*(1.0+.45*sin(minf(t*4.0,1.57)))*pow(1.0-t,.75)+.002
		for k in 13:
			var a=k/12.0*TAU
			v.append(Vector3(cos(a)*r,sin(a)*r,-t*1.35))
			n.append(Vector3(cos(a),sin(a),0))
			u.append(Vector2(k/12.0,t))
	for i in 12: for k in 12: var o=i*13+k; ix.append_array([o,o+1,o+13,o+1,o+14,o+13])
	var A=[]
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX]=v
	A[Mesh.ARRAY_NORMAL]=n
	A[Mesh.ARRAY_TEX_UV]=u
	A[Mesh.ARRAY_INDEX]=ix
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,A)
	return m
func setup(c,g):
	car=c
	game=g
	var m0=c.node.get_child(0)
	var pipe:Vector3=m0.get_meta("exhaust",Vector3(.72,.315,-2.38))
	var lamp:Vector3=m0.get_meta("lamp",Vector3(.66,.60,2.42))
	nose=lamp.z-.12
	if puff==null:
		puff=soft(96,1.2,true)
		flare=soft(96,2.6,false)
		cone=jet()
	for s in [-1.0,1.0]:
		var m=MeshInstance3D.new()
		m.mesh=cone
		var sm=ShaderMaterial.new()
		sm.shader=load("res://shaders/flame.gdshader")
		m.material_override=sm
		m.position=Vector3(s*pipe.x,pipe.y,pipe.z)
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb=AABB(Vector3(-.3,-.3,-2.2),Vector3(.6,.6,2.4))
		m.visible=false
		add_child(m)
		flames.append(m)
	if car.player:
		flash=OmniLight3D.new()
		flash.light_color=Color(1.0,.62,.30)
		flash.omni_range=5.0
		flash.position=Vector3(0,.5,-3.0)
		flash.light_energy=0.0
		flash.visible=false
		add_child(flash)
	gm=StandardMaterial3D.new()
	gm.albedo_texture=flare
	gm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	gm.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	gm.disable_fog=true
	for s in [-1.0,1.0]:
		var q=MeshInstance3D.new()
		var qm=QuadMesh.new()
		qm.size=Vector2(.95,.95) if m0.has_meta("front") else Vector2(1.5,1.5)
		q.mesh=qm
		q.material_override=gm
		q.position=Vector3(s*lamp.x,lamp.y,lamp.z)
		q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visible=false
		add_child(q)
		glow.append(q)
	pm=ParticleProcessMaterial.new()
	pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents=Vector3(.95,.05,.15)
	pm.direction=Vector3(0,.55,-1)
	pm.spread=16
	pm.inherit_velocity_ratio=.78 # the air behind a car drags the dust along
	pm.initial_velocity_min=1.5
	pm.initial_velocity_max=4.5
	pm.gravity=Vector3(0,.35,0)
	pm.damping_min=1.0
	pm.damping_max=5.0
	pm.scale_min=.5
	pm.scale_max=1.0
	pm.angle_min=-180
	pm.angle_max=180
	pm.angular_velocity_min=-50
	pm.angular_velocity_max=50
	var sc=CurveTexture.new()
	var cu=Curve.new()
	cu.max_value=4.0
	cu.add_point(Vector2(0,.5))
	cu.add_point(Vector2(1,3.6))
	sc.curve=cu
	pm.scale_curve=sc
	var gr=GradientTexture1D.new()
	var g1=Gradient.new()
	g1.offsets=PackedFloat32Array([0,.12,1])
	g1.colors=PackedColorArray([Color(1,1,1,0),Color(1,1,1,1),Color(1,1,1,0)])
	gr.gradient=g1
	pm.color_ramp=gr
	spray=GPUParticles3D.new()
	spray.amount=56 if car.player else 18
	spray.lifetime=.9
	spray.local_coords=false
	spray.process_material=pm
	spray.position=Vector3(0,.18,-1.9)
	spray.emitting=false
	spray.visibility_aabb=AABB(Vector3(-6,-2,-30),Vector3(12,8,34))
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var qm=QuadMesh.new()
	qm.size=Vector2(.9,.9)
	var mt=StandardMaterial3D.new()
	mt.albedo_texture=puff
	mt.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.vertex_color_use_as_albedo=true
	mt.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	mt.billboard_keep_scale=true
	mt.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mt.roughness=1.0
	mt.proximity_fade_enabled=false
	qm.material=mt
	spray.draw_pass_1=qm
	add_child(spray)
func new_circuit(B:Dictionary,noise:Texture2D): # lamps on at night and in bad weather
	for f in flames: f.material_override.set_shader_parameter("noise",noise)
	var bad=B.weather in ["fog","rain","snow","sand"]
	var on=B.night or bad
	for q in glow: q.visible=on
	gm.albedo_color=Color(1.0,.95,.85)*(0.9 if B.night else 0.45)
	car.lamps_on=on
	Garage.headlamps(car.node.get_child(0),on)
	if beam: beam.queue_free(); beam=null
	if B.night:
		beam=SpotLight3D.new()
		beam.position=Vector3(0,.72,nose)
		beam.rotation=Vector3(-.05,PI,0)
		beam.spot_range=78.0 if car.player else 34.0
		beam.spot_angle=31.0
		beam.spot_angle_attenuation=.7
		beam.spot_attenuation=.9
		beam.light_energy=34.0 if car.player else 14.0
		beam.light_color=Color(1.0,.95,.86)
		beam.shadow_enabled=false
		if not car.player:
			beam.distance_fade_enabled=true
			beam.distance_fade_begin=90.0
			beam.distance_fade_length=40.0
		add_child(beam)
func tick(dt:float,B:Dictionary,calm:bool):
	var c=car
	power=move_toward(power,1.0 if c.turbo_on and c.v>8.0 and not calm else 0.0,dt*(9.0 if c.turbo_on else 5.0))
	for f in flames:
		f.visible=power>.02
		f.material_override.set_shader_parameter("power",power)
	if flash:
		flash.visible=power>.02
		flash.light_energy=power*(1.6+randf()*.9)*(2.2 if B.night else 1.0)
	# what the tyres throw up depends on the ground
	var want=0.0
	var col=Color(.8,.83,.86,.30)
	var v=clampf((c.v-6.0)/50.0,0,1)
	if c.offroad:
		want=v*1.4
		col={"snow":Color(.93,.95,.98,.62),"sand":Color(.72,.44,.27,.60) if B.red else Color(.84,.68,.45,.60)}.get(B.kind,Color(.46,.40,.31,.50))
	elif c.slip>.88 and c.v>24.0 and B.wet<.3 and not B.snow and c.player:
		want=clampf((c.slip-.88)*8.0,0,1)
		col=Color(.86,.86,.88,.34)
	elif B.weather=="rain" or B.wet>=.7:
		want=v
		col=Color(.74,.78,.82,.26 if c.player else .42)
	elif B.snow:
		want=v*.8
		col=Color(.93,.95,.98,.24 if c.player else .42)
	elif B.weather=="sand":
		want=v*.8
		col=Color(.80,.62,.40,.22 if c.player else .40)
	if B.night: col=Color(col.r*.55,col.g*.55,col.b*.6,col.a)
	if calm: want=0.0
	spray.emitting=want>.05
	if spray.emitting:
		pm.color=col
		spray.amount_ratio=clampf(want,.1,1.0)
