class_name Intro extends CanvasLayer
# The start of the game, as in the original: the car slides into a dark studio over a blue mirror floor, engine howling, then the logo.
signal over
const IN=.35; const STOP=3.1; const END=7.6; const X0=22.0
var g; var t:=0.0; var car:Node3D; var mir:Node3D; var cam:Camera3D; var wheels:=[]; var vp:SubViewport; var box:SubViewportContainer
var logo:Control; var black:ColorRect; var leaving:=-1.0; var pan:AudioEffectPanner; var pops:=[]; var ground:=0.0; var f1:Font; var f2:Font
func start(game):
	g=game; layer=5; name="Intro"
	box=SubViewportContainer.new(); box.stretch=true; box.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(box)
	vp=SubViewport.new(); vp.own_world_3d=true; vp.msaa_3d=Viewport.MSAA_4X; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; box.add_child(vp)
	g.get_viewport().disable_3d=true # the circuit waits
	var S=Node3D.new(); vp.add_child(S)
	var E=Environment.new(); E.background_mode=Environment.BG_COLOR; E.background_color=Color("#010309")
	E.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; E.ambient_light_color=Color("#8fb4ff"); E.ambient_light_energy=.16
	E.tonemap_mode=Environment.TONE_MAPPER_AGX; E.tonemap_exposure=1.5; E.glow_enabled=true; E.glow_intensity=.5; E.glow_bloom=.06
	# long light boxes above the car, only seen as reflections in the paint
	var sky=Sky.new(); var sm=ShaderMaterial.new(); sm.shader=Shader.new()
	sm.shader.code="shader_type sky; float b(float v,float a,float c,float s){ return smoothstep(a-s,a+s,v)*(1.0-smoothstep(c-s,c+s,v)); } void sky(){ vec3 d=EYEDIR; vec3 c=mix(vec3(.004,.010,.035),vec3(.01,.03,.10),smoothstep(-.1,.5,d.y)); if(d.y>.02){ vec2 p=d.xz/d.y; c+=vec3(1.5,1.7,2.1)*b(p.y,.15,.75,.05)*b(p.x,-4.5,4.5,.6); c+=vec3(.25,.55,1.6)*b(p.y,-2.4,-1.5,.12)*b(p.x,-6.0,6.0,1.0); c+=vec3(.9,1.05,1.4)*b(p.y,2.6,3.3,.15)*b(p.x,-7.0,7.0,1.0);} else c+=vec3(.02,.08,.30)*smoothstep(0.0,-.4,d.y); COLOR=c; }"
	sky.sky_material=sm; sky.radiance_size=Sky.RADIANCE_SIZE_512; E.sky=sky; E.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	var we=WorldEnvironment.new(); we.environment=E; S.add_child(we)
	lamp(S,Vector3(3,9,7),Color.WHITE,1.5,true); lamp(S,Vector3(-8,3,-7),Color("#5f9cff"),2.2,false); lamp(S,Vector3(0,1.2,9),Color("#4d7dff"),.35,false)
	car=copy_car(); S.add_child(car)
	mir=Node3D.new(); S.add_child(mir); mir.add_child(copy_car())
	for c in [car,mir.get_child(0)]: for q in c.get_child(0).get_children(): if q.name!="Body": wheels.append(q)
	var low=1e9
	for q in car.get_child(0).get_children(): if q.name!="Body": low=minf(low,(q.transform*q.get_aabb()).position.y)
	ground=-low
	glow(S,Vector2(90,90),Vector3(0,0,-4),Vector3(-PI/2,0,0),"COL=mix(vec3(.030,.120,.620),vec3(.006,.030,.200),smoothstep(0.0,.11,r)); COL=mix(COL,vec3(.0006,.002,.010),smoothstep(.07,.30,r)); A=mix(.60,.85,smoothstep(0.0,.20,r))*(1.0-smoothstep(.40,.5,r));")
	for q in 3: glow(S,Vector2(70,.05),Vector3(0,.004,2.6+q*1.8),Vector3(-PI/2,0,0),"COL=vec3(.12,.30,1.0); A=%.2f*(1.0-smoothstep(.15,.5,abs(UV.x-.5)));"%(.34-q*.08))
	glow(S,Vector2(120,60),Vector3(0,6,-40),Vector3.ZERO,"COL=vec3(.010,.035,.160); A=.75*pow(1.0-smoothstep(0.0,.5,r),2.0);")
	cam=Camera3D.new(); cam.fov=28; cam.near=.1; cam.far=300; S.add_child(cam); cam.current=true
	f1=load("res://assets/fonts/ChakraPetch-700italic.woff2"); f2=load("res://assets/fonts/ChakraPetch-600.woff2")
	logo=Control.new(); logo.set_anchors_preset(Control.PRESET_FULL_RECT); logo.mouse_filter=Control.MOUSE_FILTER_IGNORE; logo.draw.connect(draw_logo); add_child(logo)
	stripes=SubViewport.new(); stripes.size=Vector2i(1400,360); stripes.transparent_bg=true; stripes.render_target_update_mode=SubViewport.UPDATE_ALWAYS; stripes.disable_3d=true; add_child(stripes)
	var l=Control.new(); l.size=Vector2(1400,360); l.draw.connect(func(): letters(l,0,Color.WHITE)); stripes.add_child(l)
	fill=TextureRect.new(); fill.texture=stripes.get_texture(); fill.mouse_filter=Control.MOUSE_FILTER_IGNORE; fill.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	var m=ShaderMaterial.new(); m.shader=Shader.new()
	m.shader.code="shader_type canvas_item; uniform float on=0.0; uniform float shine=-1.0; void fragment(){ vec4 c=texture(TEXTURE,UV); float y=fract(UV.y*360.0/9.0); float s=smoothstep(0.0,.08,y)*(1.0-smoothstep(.55,.63,y)); float g=exp(-pow((UV.x+UV.y*.10-shine)*9.0,2.0)); COLOR=vec4(mix(vec3(.90,.95,1.0),vec3(1.0),g),c.a*max(s,g*.95)*on); }"
	fill.material=m; logo.add_child(fill)
	black=ColorRect.new(); black.color=Color.BLACK; black.set_anchors_preset(Control.PRESET_FULL_RECT); black.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(black)
	# the sound travels with the car, from the right loudspeaker to the middle
	pan=AudioEffectPanner.new(); pan.pan=.85; AudioServer.add_bus_effect(g.sfx.bus,pan)
	AudioServer.set_bus_volume_db(g.sfx.bus,5.0)
	g.sfx.on(); g.sfx.engine(.96,1.0); pose(0.0)
var stripes:SubViewport; var fill:TextureRect
func lamp(S,from:Vector3,c:Color,e:float,sh:bool):
	var l=DirectionalLight3D.new(); l.light_color=c; l.light_energy=e; l.shadow_enabled=sh; S.add_child(l); l.look_at_from_position(from,Vector3.ZERO)
func glow(S,size:Vector2,at:Vector3,rot:Vector3,code:String):
	var m=MeshInstance3D.new(); var q=QuadMesh.new(); q.size=size; m.mesh=q; m.position=at; m.rotation=rot; var sm=ShaderMaterial.new(); sm.shader=Shader.new()
	sm.shader.code="shader_type spatial; render_mode unshaded,cull_disabled,shadows_disabled; void fragment(){ float r=length(UV-.5); vec3 COL; float A; %s ALBEDO=COL; ALPHA=A; }"%code
	m.material_override=sm; m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; S.add_child(m)
func copy_car()->Node3D: # the same car with the player's own paint
	var n=Node3D.new(); var from=g.cars[0].node.get_child(0); var m=from.duplicate(); m.visible=true; n.add_child(m)
	for q in m.get_children(): q.transparency=0.0; q.lod_bias=8.0
	return n
func pose(dt:float):
	var D=STOP-IN; var u=clampf((t-IN)/D,0,1); var x=X0*pow(1-u,3); var v=3*X0/D if t<IN else 3*X0*(1-u)*(1-u)/D
	var yaw=.16*sin(minf(1,u*1.15)*PI)*(1-u*.4); var ts=t-STOP
	var pitch=.028*sin(u*PI)*(1-u*.3) if u<1 else -.014*exp(-ts*3.5)*sin(ts*11)
	car.transform=Transform3D(Basis.from_euler(Vector3(pitch,-PI/2+yaw,0),EULER_ORDER_YXZ),Vector3(x,ground,0))
	mir.transform=Transform3D(Basis.from_scale(Vector3(1,-1,1)),Vector3.ZERO); mir.get_child(0).transform=car.transform
	for w in wheels: w.rotation.x+=v*dt/.34
	var k=smoothstep(0.0,7.0,t); var s=box.size; var wide=s.x/maxf(1.0,s.y)
	cam.keep_aspect=Camera3D.KEEP_HEIGHT; var far=maxf(1.0,1.72/wide) # upright pictures: step back
	cam.look_at_from_position(Vector3(1.4-2.2*k,1.25+.2*k,(13.2-1.2*k)*far),Vector3(.4-.6*k,1.95,0))
	pan.pan=clampf(x/9.0,0,1)*.85
	var rpm=.13; var load=.2; var skid=0.0
	if u<1:
		rpm=lerpf(.96,.32,u); load=1.0 if u<.12 else .25
		for d in [.3,.55,.78]: if u>d: rpm+=.28*exp(-(u-d)*14)
		if u>.12 and u<.9: skid=.6*sin((u-.12)/.78*PI)
	else:
		for b in [.9,1.55]:
			var q=ts-b
			if q>0 and q<.5: rpm=maxf(rpm,.13+.7*sin(minf(1,q/.12)*PI*.5)*exp(-maxf(0,q-.12)*7)); load=1.0 if q<.15 else load
			if q>.2 and not (b in pops): pops.append(b); g.sfx.shot(g.sfx.lib.blowoff,.35,1.25)
	g.sfx.engine(rpm,load); g.sfx.set_loop("skid",skid,.9+.2*(1-u)); g.sfx.set_loop("wind",.25*(1-u),1.0)
func letters(on:Control,w:int,c:Color):
	var x=0.0; var s="XJ 220"; var wide=0.0
	for q in s: wide+=f1.get_string_size(q,HORIZONTAL_ALIGNMENT_LEFT,-1,232).x+13
	x=(1400-wide+13)*.5
	for q in s:
		if w==0: on.draw_char(f1,Vector2(x,236),q,232,c)
		else: on.draw_char_outline(f1,Vector2(x,236),q,232,w,c)
		x+=f1.get_string_size(q,HORIZONTAL_ALIGNMENT_LEFT,-1,232).x+13
func draw_logo():
	var a=smoothstep(STOP-.4,STOP+.5,t); if a<=0: return
	var S=logo.size; var k=minf(S.x*.86,S.y*1.5)/1400.0*lerpf(.97,1.0,a); var at=Vector2((S.x-1400*k)*.5,S.y*.045-14*(1-a))
	logo.draw_set_transform(at,0,Vector2(k,k))
	for q in [[30,Color("#0a2766"),0.0],[19,Color("#d7e6ff"),.15],[9,Color("#0a2766"),.3]]: letters(logo,q[0],Color(q[1],smoothstep(STOP-.4+q[2],STOP+.4+q[2],t)))
	var b=smoothstep(STOP+.5,STOP+1.3,t); fill.position=at; fill.size=Vector2(1400,360)*k
	fill.material.set_shader_parameter("on",b); fill.material.set_shader_parameter("shine",lerpf(-.3,1.4,clampf((t-STOP-1.6)/1.6,0,1)))
	var c=Color(Color("#cfe0ff"),b); logo.draw_rect(Rect2(330,304,230,4),c); logo.draw_rect(Rect2(840,304,230,4),c)
	var x=0.0; for q in "RACING": x+=f2.get_string_size(q,HORIZONTAL_ALIGNMENT_LEFT,-1,40).x+22
	x=700-(x-22)*.5
	for q in "RACING": logo.draw_char(f2,Vector2(x,320),q,40,c); x+=f2.get_string_size(q,HORIZONTAL_ALIGNMENT_LEFT,-1,40).x+22
	logo.draw_set_transform(Vector2.ZERO)
	var p=smoothstep(STOP+1.0,STOP+2.0,t)*(.65+.35*cos((t-STOP)*3.9)); var fs=int(S.y*.018)+2
	if not quiet: logo.draw_string(f2,Vector2(0,S.y*.955),"P R E S S   A N Y   K E Y",HORIZONTAL_ALIGNMENT_CENTER,S.x,fs,Color(.86,.91,1.0,.9*p))
var quiet:=false # for the film
var hold:=false
func _process(dt:float):
	dt=minf(dt,.05); t+=dt; pose(dt); logo.queue_redraw()
	black.color.a=1.0-smoothstep(.05,.7,t)
	if leaving>=0.0:
		leaving+=dt; black.color.a=maxf(black.color.a,smoothstep(0.0,.5,leaving)); AudioServer.set_bus_volume_db(g.sfx.bus,lerpf(5.0,-40.0,clampf(leaving/.5,0,1)))
		if leaving>.55: finish()
	elif t>END and not hold: leaving=0.0
func _input(e):
	if not (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton): return
	get_viewport().set_input_as_handled()
	if e.is_pressed() and not e.is_echo() and t>.3 and leaving<0.0: leaving=0.0
func finish():
	set_process(false)
	for i in range(AudioServer.get_bus_effect_count(g.sfx.bus)-1,-1,-1): if AudioServer.get_bus_effect(g.sfx.bus,i)==pan: AudioServer.remove_bus_effect(g.sfx.bus,i)
	AudioServer.set_bus_volume_db(g.sfx.bus,0.0); g.sfx.off(); g.get_viewport().disable_3d=false; over.emit(); queue_free()
