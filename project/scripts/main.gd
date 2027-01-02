extends Node3D
# Race logic ported one to one from the existing game: same numbers, same opponents, same camera.
const TOP=76.0; const TURBO_TOP=92.0; const LAPS=3; const GEARS=[0,21,36,50,62,74,100]
# name, colour, metal, roughness, lacquer, flakes, second colour (seen at an angle), its strength
const PAINTS=[["Silver Mist","#c4c8cf",.45,.34,1.0,.0],["Midnight Blue","#1f3f7a",.45,.34,1.0,.0],["Racing Green","#1d4a32",.45,.34,1.0,.0],["Monza Red","#b3121f",.45,.34,1.0,.0],
	["Glacier White","#eef1f2",.10,.30,1.0,.15],["Chalk Grey","#b9b8b1",.0,.38,1.0,.0],["Nardo Grey","#686d71",.0,.38,1.0,.0],["Graphite","#2b2f34",.70,.30,1.0,.8],["Obsidian Black","#08090b",.40,.22,1.0,.5],["Satin Black","#15171a",.35,.52,.0,.0],["Liquid Steel","#8d949b",.95,.26,.6,.0],["Satin Bronze","#7a5a3c",.85,.46,.0,.0],
	["Miami Blue","#00a3c7",.0,.34,1.0,.0],["Riviera Blue","#1478d4",.15,.32,1.0,.2],["Electric Blue","#0a37e0",.55,.28,1.0,.9],["Petrol","#0c4a54",.60,.30,1.0,.8,"#1fa6a0",.35],["Acid Green","#8fd400",.0,.34,1.0,.0],["Python Green","#1fae3b",.10,.32,1.0,.2],["Signal Yellow","#f7c600",.0,.34,1.0,.0],["Lava Orange","#f0480f",.10,.32,1.0,.3],
	["Papaya","#ff7a14",.0,.34,1.0,.0],["Rubystone","#c4124f",.25,.30,1.0,.6],["Ultra Violet","#4a1c9c",.55,.28,1.0,.9,"#b0208c",.55],["Midnight Aurora","#12324a",.70,.24,1.0,1.0,"#7a2bd6",.85]]
const RIVALS=[["V. Kessler","#eef0f2"],["R. Okada","#e9b923"],["M. Dubois","#25282e"],["L. Bergström","#e5702a"],["A. Ferraro","#6b3fb3"],["B. Rahalo","#2e86c9"],["H. Pescarolo","#c0392b"],["R. Dyson","#1a7a4c"],["T. Rosberg","#f2c12e"],["M. Avory","#8a8f98"],["P. Nielsien","#4b2e83"],["M. Thackwell","#d6673a"],["R. Barclay","#1f6f78"],["M. Price","#9c1f3c"],["J. Gee","#5c8a3a"],["D. Sullivan","#e8e4da"],["B. Hatch","#333c4a"],["C. Moreau","#b5853f"],["S. Lindqvist","#7fa8c9"]]
var selected:=10 # circuit 0..35, three per country
var country:int:
	get: return selected/3
class Car:
	var name:String; var hex:Color; var player:=false; var node:Node3D; var body:MeshInstance3D; var wheels:=[]; var fronts:=[]; var tail:Material; var plates:=[]; var paint:ShaderMaterial; var mats:=[]; var front:=1.343; var rear:=1.293; var radius:=.34
	var prog:=0.0; var x:=0.0; var v:=0.0; var steer:=0.0; var lat:=0.0; var done:=false; var finish_t:=INF; var lap_idx:=-1; var lap_start:=0.0; var laps:=[]; var best:=INF; var hit_cd:=0.0; var slip:=0.0; var offroad:=false; var dive:=0.0; var spin:=0.0; var fade:=1.0
	var skill:=0.9; var rank:=0.0; var aggr:=0.5; var cons:=0.0; var react:=0.0; var boost:=1.0; var id:=0; var tgt:=INF; var w:=INF; var n:=0; var fwd:=Vector3.FORWARD
	var throttle:=false; var brake:=false; var turbo_on:=false; var boosting:=false; var inp_steer:=0.0; var lamps_on:=false; var fx:CarFx
	var seat:=0; var slot:=0; var team:=0; var turbo:=100.0; var fuel:=100.0; var gear:=1; var manual:=false; var quick:=7.0; var out:=false # out = stopped without fuel
	var pit:=0; var stand:=0.0; var pit_lap:=0; var pit_fill:=0.0; var filling:=false; var tank_t:=0.0 # pit: 0 racing, 1 on the way in, 2 standing, 3 leaving
var T:Track; var world:World; var cars:=[]; var mode:="boot"; var race_t:=0.0; var count_t:=0.0; var cam:Camera3D; var cam_mode:=0; var shake:=0.0; var attract:=0.0; var paint_idx:=1; var last_lit:=0; var demo:=false; var paused_from:="race"; var muted:=false
var cam_off:=Vector3.ZERO; var chase_init:=false; var cam_pos:=Vector3.ZERO; var cam_init:=false; var ui:UI; var music:AudioStreamPlayer; var sfx; var args:PackedStringArray; var finish_wait:=0.0; var laps:={}; var career:Career; var season:Career; var quick:=true; var picked:=-1; var before:=[]; var index:=[]; var loaded:=""; var busy:=false; var note:=""; var rand_state=RandomNumberGenerator.new()
var player:Player; var drivers:=[Controls.new(0),Controls.new(1)]; var two:=false; var solo:=false; var field:=[]; var ui2:UI; var halves:=[]; var eye2:={}; var paint2:=3; var own:=false; var picture:=1; var podium:Podium; var editor:Editor
const SECOND=18 # the team mate's car, driven by player two
func humans()->Array: return [cars[0],cars[SECOND]] if two else [cars[0]]
func ui_of(c)->UI: return ui2 if c.seat==1 and ui2!=null else ui
func _ready():
	get_tree().auto_accept_quit=false
	args=OS.get_cmdline_user_args(); place_window(); Input.use_accumulated_input=false
	ui=UI.new(); ui.game=self; var cl=CanvasLayer.new(); add_child(cl); cl.add_child(ui); ui.loading(true); await get_tree().process_frame; await get_tree().process_frame
	music=AudioStreamPlayer.new(); add_child(music); player=Player.new(); add_child(player); player.setup(music)
	load_state(); for a in args: if a.begins_with("--track="): selected=int(a.substr(8))
	var fi=FileAccess.open("res://data/index.bin",FileAccess.READ); index=fi.get_var(); fi.close(); season=Career.auto(); await load_circuit(selected)
	if cam==null: cam=Camera3D.new(); add_child(cam)
	cam.near=0.12; cam.far=4200; cam.fov=56; cam.current=true
	sfx=Sfx.new(); add_child(sfx); setup_cars(); field=cars; reset_cars(); place_cars(0.0); quality()
	print("ready after ",Time.get_ticks_msec()," ms"); ui.loading(false)
	if not Test.wanted() or args.has("--intro"): await show_intro()
	to_menu(); Test.start(self)
func show_intro(): # the car slides into the studio; any key goes on to the menu
	var i=Intro.new(); add_child(i); i.start(self)
	if args.has("--intro"): Test.intro(self,i)
	await i.over
func quality():
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	for a in args:
		if a.begins_with("--scale=") or a.begins_with("--shots=") or a.begins_with("--burst=") or a in ["--ab","--taa","--msaa"]: fixed_scale=true
	get_viewport().mesh_lod_threshold=1.2
	get_viewport().fsr_sharpness=1.0
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	get_viewport().texture_mipmap_bias=0.0
	if args.has("--noshadow"): world.sun.shadow_enabled=false
	if args.has("--nossao"): world.env.ssao_enabled=false
	if args.has("--nocars"):
		for c in cars: c.node.scale=Vector3.ONE*.001
	var vp=get_viewport(); vp.use_taa=false; vp.msaa_3d=Viewport.MSAA_4X; vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale=clampf(2560.0/get_window().size.x,0.6,1.0)
	for a in args:
		if a.begins_with("--scale="): vp.scaling_3d_scale=float(a.substr(8))
		if a=="--taa": vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale=1.0; vp.use_taa=true
		if a=="--aa=fsr2": vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2; vp.use_taa=false
		if a=="--aa=msaa": vp.use_taa=false; vp.msaa_3d=Viewport.MSAA_4X
		if a=="--aa=msaa2": vp.use_taa=false; vp.msaa_3d=Viewport.MSAA_2X

	pace()
func pace(): # a limit of our own next to the screen's rhythm makes both drift apart and drops pictures, so it is only used on faster screens
	var hz=DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	Engine.max_fps=0 if args.has("--novsync") or hz<76.0 else 60 # more than 60 only makes the laptop hot, and then slow
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if args.has("--novsync") else DisplayServer.VSYNC_ENABLED)
	paced_for=get_window().current_screen
var paced_for:=-1
func place_window():
	for i in args.size():
		if args[i].begins_with("--at="): var q=args[i].substr(5).split_floats(","); get_window().mode=Window.MODE_WINDOWED; get_window().position=Vector2i(int(q[0]),int(q[1])); get_window().size=Vector2i(int(q[2]),int(q[3])); get_window().mode=Window.MODE_FULLSCREEN if args.has("--full") else Window.MODE_WINDOWED; return
	if not OS.has_feature("editor"): get_window().mode=Window.MODE_FULLSCREEN
func hexc(h)->Color: return Color(h)
func setup_cars():
	var sh=load("res://shaders/paint.gdshader")
	for i in 20:
		var c=Car.new(); c.id=i; c.player=i==0; c.team=Career.TEAM_OF[i]; c.name=drivers[0].name if i==0 else RIVALS[i-1][0]; c.hex=hexc(PAINTS[mini(paint_idx,PAINTS.size()-1)][1] if i==0 else RIVALS[i-1][1]); c.node=Node3D.new(); c.node.rotation_order=EULER_ORDER_YXZ; add_child(c.node)
		var m=Garage.build(c.team); c.node.add_child(m); c.paint=ShaderMaterial.new(); c.paint.shader=sh; c.paint.set_shader_parameter("col",c.hex); if i==0: coat(c)
		var make=m.has_meta("front") # one of the other makes: these come ready from dev/cars.gd
		if make: c.tail=Garage.dress(m,c.paint); c.front=m.get_meta("front"); c.rear=m.get_meta("rear"); c.radius=m.get_meta("radius"); c.plates=Garage.plates(self,m,c.name.replace(".","").left(5).to_upper().strip_edges()+" %d"%(i+1))
		for q in m.get_children():
			if i>0: q.lod_bias=0.6
			for s in (0 if make else q.mesh.get_surface_count()):
				var o:BaseMaterial3D=q.mesh.surface_get_material(s); var nm=o.resource_name; var use:Material
				if nm=="Bootok0021Mtl": c.paint.set_shader_parameter("tex",o.albedo_texture); use=c.paint
				else:
					use=o.duplicate(); use.cull_mode=o.cull_mode
					if nm.begins_with("Glass"): use.albedo_color=Color(.02,.03,.03,.72); use.metallic=0.0; use.roughness=.04; use.metallic_specular=.9
					elif nm=="Lightlod0031Mtl": c.tail=use; use.emission_enabled=true; use.emission=Color(1,.25,.15); use.emission_texture=o.albedo_texture; use.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY; use.emission_energy_multiplier=.5
					elif nm.begins_with("Wheelrb1"): use.metallic=.85; use.roughness=.3
					elif nm.begins_with("Wheelrb"): use.metallic=0.0; use.roughness=.85; if use.albedo_texture==null: use.albedo_color=Color(.02,.02,.02)
					if nm=="Bootok1Mtl":
						use.roughness=.8
						use.metallic_specular=.12
					if not nm.begins_with("Glass"): use.emission_enabled=nm=="Lightlod0031Mtl"
					c.mats.append(use)
				q.set_surface_override_material(s,use)
			if q.name=="Body": c.body=q
			else:
				c.wheels.append(q); if String(q.name).begins_with("Wheel_F"): c.fronts.append(q)
		var dark=contact_shadow(c.node)
		if make: dark.scale=Vector3(m.get_meta("width")/2.05,1,(c.front+c.rear)/2.636); dark.position.z=(c.front-c.rear)*.5-.03*dark.scale.z
		c.fx=CarFx.new(); c.node.add_child(c.fx); c.fx.setup(c,self); c.fx.new_circuit(world.B,world.noise_tex)
		cars.append(c)
func set_paint(i): paint_idx=i; coat(cars[0]); save_state()
func set_two(on:bool): # the second human takes over the team mate's car
	two=on
	var c=cars[SECOND]
	c.player=on
	c.seat=1 if on else 0
	c.name=drivers[1].name if on else RIVALS[SECOND-1][0]
	cars[0].name=drivers[0].name
	if on:
		if paint2==paint_idx: paint2=(paint_idx+2)%PAINTS.size()
		coat(c,paint2)
	else:
		c.hex=hexc(RIVALS[SECOND-1][1])
		for q in [["col",c.hex],["metal",.45],["rough",.34],["coat",1.0],["flakes",0.0],["flip",Color(0,0,0,0)]]: c.paint.set_shader_parameter(q[0],q[1])
func coat(c:Car,which:=-1):
	var p=PAINTS[which if which>=0 else paint_idx]
	c.hex=hexc(p[1])
	for q in [["col",c.hex],["metal",p[2]],["rough",p[3]],["coat",p[4]],["flakes",p[5]],["flip",Color(hexc(p[6]),p[7]) if p.size()>6 else Color(0,0,0,0)]]: c.paint.set_shader_parameter(q[0],q[1])
func reset_cars():
	for i in range(1,20): var c=cars[i]; c.rank=((i*7)%19)/18.0; c.aggr=((i*11)%19)/18.0; c.cons=1-((i*5)%19)/18.0; c.react=0.12+((i*13)%19)/18.0*0.38
	cars[0].skill=.92; field_skill(); var order=range(1,20); order.insert(14,0)
	if two: order.erase(SECOND); order.insert(15,SECOND)
	for slot in 20:
		var c=cars[order[slot]]; c.slot=slot; c.tgt=INF; c.w=INF; c.n=c.id%8; c.prog=-8.0-slot*9; c.x=2.6 if slot%2 else -2.6; c.v=0; c.steer=0; c.lat=0; c.done=false; c.finish_t=INF; c.lap_idx=-1; c.lap_start=0; c.laps=[]; c.best=INF; c.hit_cd=0; c.throttle=false; c.brake=false; c.turbo_on=false; c.fade=1.0; c.turbo=100.0; c.boosting=false; c.fuel=100.0; c.gear=1; c.manual=false; c.quick=7.0; c.out=false; c.pit=0; c.stand=0.0; c.filling=false; c.pit_fill=0.0; c.pit_lap=1+(c.id*7+selected)%2
	for c in cars: if not (c in field): c.prog=-5000.0; c.done=true
# ---------- how good the opponents are ----------
var rival:=1.02 # the fastest opponent; grows and shrinks with how the player drives, and is saved
func field_skill(): # from the fastest to the slowest, the differences between them stay
	for c in cars: if c.id>0: c.skill=rival*(1.0+country*.004)*(.86+.14*c.rank)
func human()->Car: # the better one when two play
	if not two: return cars[0]
	return cars[0] if progress_of(cars[0])>=progress_of(cars[SECOND]) else cars[SECOND]
func speed_of(c:Car)->float: # average since the start
	var from=-8.0-c.slot*9
	return (T.L*LAPS-from)/c.finish_t if c.done and is_finite(c.finish_t) else (c.prog-from)/maxf(1.0,race_t)
func learn(share:float): # compares the player with the three best opponents and moves them closer
	if solo or (demo and not teach): return
	var me=human()
	var a=[]
	for c in field: if not c.player and not c.out and c!=me: a.append(speed_of(c))
	a.sort(); a.reverse()
	if a.size()<3: return
	var they=(a[0]+a[1]+a[2])/3.0
	var ahead=speed_of(me)/they-1.0-me.slot*9.0/(T.L*LAPS) # the player starts behind and should be able to win
	rival=clampf(rival+clampf(ahead*1.3*share,-.03,.09),.84,1.30)
	field_skill()
	if not demo: save_state()
var teach:=false # tests only
func physics(c:Car,dt:float):
	var W=career if c.player and not demo else null # a damaged car pulls, brakes and steers less well
	if W!=null: W.sel=c.seat
	var M=Career.TEAMS[c.team] # each make has its own character
	var k=T.k_at(c.prog); var G=T.grip*M[5]*(M[6] if T.d.env.get("wet",0.0)>.5 else 1.0); var top=TURBO_TOP if c.turbo_on else TOP; var kick=1.35 if c.turbo_on else 1.0
	if W!=null: G*=W.grip(); kick=1.0+(kick-1.0)*W.boost(); top=TOP*W.top()+(top-TOP)*W.boost()
	top*=M[3]*(1.0 if c.player else 1.0+maxf(0.0,c.skill-1.12)*.5); var lane=Pits.inside(T,c); c.offroad=absf(c.x)>8.3 and not lane; var a=0.0
	if c.fuel<=0.0 and not c.done: c.throttle=c.throttle and lane and c.v<5.0; c.turbo_on=false # in the pit lane the crew pushes
	if c.brake: a=-28.0*(0.55+0.45*G)*(W.brakes() if W!=null else 1.0)
	elif c.throttle: a=kick*(14.0*pow(maxf(0,1-c.v/top),0.8)+2)*(W.pull() if W!=null else 1.0)*M[4]*gear_pull(c)-1.5
	else: a=-(1.5+0.0012*c.v*c.v)
	if c.v>top: a=minf(a,-5)
	if c.manual and c.v>GEARS[c.gear]*1.03: a=minf(a,-7) # the engine is at its limit in this gear
	if c.offroad and c.v>32: a=minf(a,-16)
	if lane and c.v>Pits.LIMIT: a=minf(a,-20)
	if not c.done and mode!="count": c.fuel=maxf(0.0,c.fuel-dt*thirst*M[7]*((.20 if c.v>1.0 else .02)+(.42+.62*c.v/TOP if c.throttle else .05*c.v/TOP)+(.55 if c.turbo_on else 0.0)))
	c.v=clampf(c.v+a*dt,0,TURBO_TOP+3); c.steer+=(c.inp_steer-c.steer)*minf(1,dt*c.quick); var sf=minf(1,0.25+c.v/22); c.lat=(c.steer+(W.drag()*(.6+.4*sin(race_t*.7)) if W!=null else 0.0))*15*G*sf-k*c.v*c.v*0.30; c.x+=c.lat*dt; c.hit_cd-=dt
	if absf(c.x)>Track.WALL:
		c.x=signf(c.x)*Track.WALL; c.lat=0
		if c.v>10 and c.hit_cd<=0:
			if c.player:
				sfx.crash(clampf(c.v/65.0,0,1)); jolt(c,0.6)
				if W!=null: W.crash(clampf(c.v/75.0,0,1),rand_state)
			c.v*=0.7; c.hit_cd=0.6
	c.prog+=c.v*dt; c.slip=minf(1,absf(k)*c.v*c.v*0.3/(15.0*G))
	if not c.manual: c.gear=gear_of(c.v)
var thirst:=1.0 # set per circuit, so that every full race asks for about one and a third tanks
func gear_pull(c:Car)->float: # in a gear that is too high the engine has little to give
	if not c.manual or c.gear<2: return 1.0
	return lerpf(.30,1.0,smoothstep(.35,1.0,c.v/GEARS[c.gear-1])) if c.v<GEARS[c.gear-1] else 1.0
func jolt(c:Car,x:float):
	if c.seat==1: eye2["shake"]=x
	else: shake=x
func gap(a:Car,b:Car)->float:
	var d=fmod(b.prog-a.prog,T.L); if d>T.L/2: d-=T.L
	elif d<-T.L/2: d+=T.L
	return d
func hash2(a:int,b:int)->float:
	var h=(imul(a,374761393)+imul(b,668265263))&0xffffffff; h=imul(h^(h>>13),1274126177); return float((h^(h>>16))&0xffffffff)/4294967296.0
func imul(a:int,b:int)->int: return (((a&0xffffffff)*(b&0xffff))+((((a&0xffffffff)*((b>>16)&0xffff))&0xffff)<<16))&0xffffffff
const LANES=[INF,-5.0,-2.5,0.0,2.5,5.0]
func ai_pit(c:Car,dt:float)->bool: # true while the pit stop decides what the car does
	if solo or c.done: return false
	var s=Pits.along(T,c.prog)
	if c.pit==0:
		c.stand=0.0
		if c.lap_idx==c.pit_lap-1 and s<-60.0 and s>-190.0: c.pit=1 # this time in
		elif c.lap_idx>=0 and c.lap_idx<LAPS-1 and s<-60.0 and s>-190.0 and c.fuel<c.pit_fill+8.0 and c.pit_lap<LAPS and c.pit!=3: c.pit=1
		return false
	var sd=Pits.side(T); var box=Pits.box_at(c.team)+c.stand*Pits.GAP; var left=box-s; var goal=c.x; var want=INF
	if s<-200.0 or s>Pits.TO+60.0: c.pit=0; return false
	match c.pit:
		1:
			if s<Pits.FROM-6.0: goal=sd*5.2; want=sqrt(Pits.LIMIT*Pits.LIMIT+2*13.0*maxf(0.0,Pits.FROM-6.0-s))
			else: goal=sd*(Pits.BOX if left<17.0 else Pits.LANE); want=minf(Pits.LIMIT,sqrt(maxf(0.0,2*9.0*(left-.4))))
			if left<.9 and absf(c.x)>8.6: want=0.0; if c.v<.4: c.pit=2; c.pit_fill=minf(97.0,(LAPS-c.lap_idx)*burn*1.12+4.0)
			if left<.9 and absf(c.x)<=8.6: want=2.5 # not beside the box yet: keep rolling
			if left<-1.5: # missed the box: a place a little further on
				if s<124.0: c.stand+=(s+7.0-box)/Pits.GAP
				else:
					c.pit=3
					if c.lap_idx<LAPS-1: c.pit_lap=c.lap_idx+1
		2:
			want=0.0; c.v=0.0; c.filling=true; c.fuel=minf(100.0,c.fuel+Pits.FLOW*dt)
			if c.fuel>=c.pit_fill:
				var clear=true
				for o in field: if o!=c and absf(o.x-sd*Pits.LANE)<1.9 and gap(o,c)>-3.0 and gap(o,c)<14.0 and o.v>3.0: clear=false
				if clear: c.pit=3; c.filling=false; c.pit_lap=99
		3:
			goal=sd*(Pits.LANE if s<Pits.TO-22.0 else 4.6); want=Pits.LIMIT if s<Pits.TO-6.0 else INF
			if s>Pits.TO+20.0: c.pit=0; c.tgt=INF; c.w=c.x; return false
	if c.pit!=2:
		for o in field: # keep a distance to whoever is in front in the same lane
			if o==c: continue
			var ds=gap(c,o)
			if ds>0.0 and ds<34.0 and absf(o.x-c.x)<2.15: want=minf(want,maxf(0.0,o.v+(ds-6.6)*.9))
	var v=c.v; var sf=minf(1,0.25+v/22); c.throttle=v<want-.3; c.brake=v>want+.5; c.w=c.x; c.tgt=INF
	c.inp_steer=clampf((goal-c.x)*.34+(0.3*T.k_at(c.prog)*v*v)/(15*T.grip*sf),-1,1)
	return true
var burn:=44.0 # what one lap takes from an average tank
func ai(c:Car,dt:float):
	c.turbo_on=false
	if (mode=="race" or mode=="finish") and race_t>=c.react and ai_pit(c,dt): return
	var v=c.v; var k=T.k_at(c.prog); var sf=minf(1,0.25+v/22); var live=mode=="race" or mode=="finish"; c.turbo_on=false
	if live and race_t<c.react: c.throttle=false; c.brake=false; c.inp_steer=0; return
	var sg=int(floor(c.prog/380.0)); var wob=c.cons*(0.6*sin(race_t*0.37+c.id*1.7)+0.4*sin(race_t*0.91+c.id*2.9)); var slip=live and not c.player and sg>0 and hash2(sg*7+c.id*131,c.id*17+3)<0.05*c.cons
	var room=T.open(c.prog-3.0,24.0+v*1.9); var lo=maxf(-5.5,room.x+1.3); var hi=minf(5.5,room.y-1.3) # closed lanes ahead
	var sure=clampf((c.skill-.94)/.14,0.0,1.0) # the better ones brake later and come closer to the limit in bends
	var line=clampf(T.lerp_at(T.line_x,c.prog+4+v*0.22)+wob*0.7*(1.0-.5*sure),lo,hi); var mk=Career.TEAMS[c.team]; var target=minf(TOP*c.skill*c.boost*mk[3],lerpf(T.lerp_at(T.line_v,c.prog+v*0.12),T.lerp_at(T.line_late,c.prog+v*0.10),sure)*sqrt(minf(1.055,c.skill)*mk[5]*(mk[6] if T.d.env.get("wet",0.0)>.5 else 1.0))*(1+0.012*wob)*(1.08 if slip else 1.0))
	var near=[]; for o in field: if o!=c: var ds=gap(c,o); if ds>-16 and ds<90: near.append(o); near.append(ds)
	for i in range(0,near.size(),2): var o=near[i]; var ds=near[i+1]; if ds<-5 and ds>-14 and o.v>v-0.5 and absf(k)<0.004: line=clampf(line+clampf(o.x-line,-1.6,1.6)*c.aggr,lo,hi)
	c.n=(c.n+1)%8
	if c.n==0:
		var best=1e9; var pick=INF; var turn=1+minf(3,absf(k)*v*v*0.05)
		for L in LANES:
			if L!=INF and (L<lo-.01 or L>hi+.01): continue
			var x=line if L==INF else L; var cost=absf(x-line)*0.16*turn+absf(x-c.x)*0.1+(0.0 if L==c.tgt else 0.35)
			for i in range(0,near.size(),2):
				var o=near[i]; var ds=near[i+1]; var close=target-o.v; var reach=12+maxf(0,v-o.v)*2.6+v*0.2
				if absf(ds)<5.2 or (absf(ds)<7.5 and absf(o.x-c.x)>1.9):
					if absf(x-o.x)<2.5 or (x-o.x)*(c.x-o.x)<0: cost+=14
				elif ds>0 and ds<reach and close>0.3: var g=absf(x-o.x); if g<2.6: cost+=(1-g/2.6)*(1-ds/reach*0.8)*(2.4+c.aggr*2.2)*minf(1,close/3)
			if cost<best: best=cost; pick=L
		c.tgt=pick
	if live and c.skill>.98 and not c.done: # turbo on the straights, from the same tank the player has
		if c.turbo<4.0: c.boosting=false
		elif c.turbo>lerpf(96.0,35.0,clampf((c.skill-.98)/.16,0.0,1.0)): c.boosting=true
		var far=((c.pit_lap if c.pit_lap<LAPS else LAPS)*T.L-c.prog)/T.L # laps until the tank is filled or the race is over
		c.turbo_on=c.boosting and v>24.0 and c.fuel>far*burn*1.12+3.0 and target>=TOP*.97 and T.lerp_at(T.line_late,c.prog+v*1.4)>TOP and absf(c.inp_steer)<.5
		if c.turbo_on: target=minf(target*1.25,TURBO_TOP)
	var goal=line if c.tgt==INF else clampf(c.tgt,lo,hi); if c.w==INF: c.w=c.x
	var rate=(4.2 if c.tgt==INF else 3.4)*minf(1,v/15+0.15)*T.grip; c.w+=clampf(goal-c.w,-rate*dt,rate*dt); var w=c.w
	for i in range(0,near.size(),2):
		var o=near[i]; var ds=near[i+1]; var dx=o.x-c.x
		if absf(ds)<6.5 and absf(dx)<3 and (absf(dx)>1.6 or absf(ds)<4.7): w=minf(w,o.x-2.35) if dx>0 else maxf(w,o.x+2.35)
		elif ds>=5 and ds<70 and absf(dx)<2.15: target=minf(target,maxf(0,o.v+(ds-7.5)*(0.55+0.25*c.aggr)))
	w=clampf(w,maxf(-5.85,lo-.25),minf(5.85,hi+.25)); if w>c.x+6.0 or w<c.x-3.2: target=minf(target,maxf(22.0,v-6.0)) # no room to move over yet: brake
	c.w=clampf(c.w,w-1.5,w+1.5); var ff=(0.3*k*v*v+(T.lerp_at(T.line_sl,c.prog)*v if c.tgt==INF else 0.0))/(15*T.grip*sf)
	c.throttle=v<target-0.2; c.brake=v>target+1.6; c.inp_steer=clampf((w-c.x)*0.3+ff,-1,1)
func key(a,b)->bool: return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)
func player_input(c:Car,dt:float): drivers[c.seat].read(c,two,dt)
func refuel(c:Car,dt:float): # standing still in the pit lane fills the tank; driving off ends it
	var was=c.filling
	c.filling=Pits.inside(T,c) and c.v<.6 and not c.throttle and c.fuel<100.0
	if not c.filling: return
	c.fuel=minf(100.0,c.fuel+Pits.FLOW*dt)
	if not was: sfx.wrench()
	if c.fuel>=100.0: ui_of(c).flash("Tank full",UI.GREEN,1.2)
func collide():
	for i in field.size():
		for j in range(i+1,field.size()):
			var a=field[i]; var b=field[j]; var ds=gap(a,b); var dx=b.x-a.x
			if absf(ds)<4.5 and absf(dx)<1.95:
				var push=(1.95-absf(dx))*0.5*(1.0 if dx>=0 else -1.0); a.x-=push; b.x+=push; var back=a if ds>0 else b; var front=b if ds>0 else a; var rel=back.v-front.v
				if rel>0: back.v=front.v-0.5; front.v+=rel*0.25
				if (a.player or b.player) and rel>3 and a.hit_cd<=0:
					sfx.bump(clampf(rel/22.0,0,1)); a.hit_cd=0.4
					for h in [a,b]:
						if not h.player: continue
						jolt(h,0.35)
						if career and not demo: career.sel=h.seat; career.crash(clampf(rel/60.0,0,.6)*.6,rand_state)
func progress_of(c)->float: return 1e9-c.finish_t if c.done and not c.out else (c.prog-1e6 if c.out else c.prog)
func standings()->Array: var s=field.duplicate(); s.sort_custom(func(a,b): return progress_of(a)>progress_of(b)); return s
static func fmt(t:float,dp:=2)->String:
	if not is_finite(t): return "—"
	var m=int(t/60); return "%d:%s"%[m,("%.*f"%[dp,t-m*60]).pad_zeros(2)]
static func nth(n)->String: return "st" if n==1 else "nd" if n==2 else "rd" if n==3 else "th"
func gear_of(v)->int:
	var g=1; while g<6 and v>GEARS[g]: g+=1
	return g
func rpm_of(v,g)->float: return clampf(0.25+0.75*(v-GEARS[g-1])/(GEARS[g]-GEARS[g-1]),0.2,1)
func step(dt:float):
	if mode=="count":
		count_t-=dt; for h in humans(): player_input(h,dt)
		if ui2 and two: ui2.lights=ui.lights; ui2.lights_off=ui.lights_off
		cars[0].turbo_on=false; sfx.engine(0.85 if cars[0].throttle else 0.2,1.0 if cars[0].throttle else 0.0,cars[0],world.B); var lit=clampi(int(floor(4-count_t)),0,3); ui.lights=4 if count_t<=0 else lit
		if lit!=last_lit and lit>0 and count_t>0: sfx.beep(440,.18); last_lit=lit
		if count_t<=0:
			sfx.beep(880,.4); mode="race"
			for h in humans(): var q=ui_of(h); q.flash("GO!",UI.GREEN,.9); q.lights=4; q.lights_off=.9
		return
	if mode=="paused" or mode=="boot": return
	if mode=="race" or mode=="finish": race_t+=dt
	var lead=cars[0].prog if not two else maxf(cars[0].prog,cars[SECOND].prog)
	for c in field:
		if c.out: c.throttle=false; c.brake=true; c.turbo_on=false
		elif not c.player or c.done or mode!="race" or demo: ai(c,dt)
		else: player_input(c,dt); c.turbo=maxf(0,c.turbo-24*dt) if c.turbo_on else minf(100,c.turbo+5*dt); refuel(c,dt)
		if not c.player or demo: c.turbo=maxf(0,c.turbo-24*dt) if c.turbo_on else minf(100,c.turbo+5*dt)
		if not c.player: c.boost=1+clampf((lead-c.prog)/1600.0,-0.02,0.03)
		if c.done and not c.player: c.throttle=c.v<TOP*0.55; c.brake=false
		physics(c,dt)
		if world.side.hit(c): # a pole of a closed lane
			c.v*=.955
			if c.player and c.hit_cd<=0.0:
				c.hit_cd=.12; sfx.pole(clampf(c.v/70.0,0,1)); jolt(c,.22)
				if career and not demo: career.sel=c.seat; career.crash(.05,rand_state)
	collide()
	if mode=="race" and not demo: dry(dt)
	for c in field:
		var li=int(floor(c.prog/T.L)); if li<=c.lap_idx: continue
		var racing=mode=="race" or mode=="finish"
		if c.lap_idx>=0 and racing:
			var lt=race_t-c.lap_start; c.laps.append(lt)
			if c.player and not c.done and li<LAPS-1: ui_of(c).flash(("Fastest lap" if lt<c.best else "Lap %d"%(li+1))+"\n"+fmt(lt)+" secs",UI.GREEN if lt<c.best else UI.TEXT,1.8)
			c.best=minf(c.best,lt)
			if c.player and li<LAPS: sfx.lap()
		c.lap_start=race_t; c.lap_idx=li
		if c==human() and li==1 and mode=="race" and not solo: learn(.5)
		if c.player and li==LAPS-1 and mode=="race" and not solo: ui_of(c).flash("Final lap\n"+("Last "+fmt(c.laps[-1])+" secs" if c.laps else ""),UI.GOLD,1.8)
		if li>=LAPS and not c.done and racing and not solo:
			c.done=true; c.finish_t=race_t
			if c==human(): learn(1.0)
			if c.player: var pl=standings().find(c)+1; ui_of(c).flash("Finish\n%d%s place · %s"%[pl,nth(pl),fmt(race_t)],UI.GOLD,2.4); sfx.finish(); over_yet()
	if mode=="race" or mode=="finish":
		var p=cars[0]; sfx.engine(rpm_of(p.v,p.gear),1.0 if p.throttle else 0.3,p,world.B)
		for h in humans(): wear(h,dt)
func over_yet(): # the race ends when every human is home or out
	if humans().all(func(h): return h.done or h.out): mode="finish"; finish_wait=2.6
func dry(dt:float): # warnings, and the end of the race for who has run out of fuel
	for h in humans():
		if h.done or h.out: continue
		h.tank_t-=dt
		if h.fuel<=0.0:
			if h.tank_t<=0.0: ui_of(h).flash("Out of fuel",UI.RED,1.6); h.tank_t=3.0
			if h.v<.8 and not Pits.inside(T,h): h.out=true; h.v=0.0; ui_of(h).flash("Out of fuel\nThe race is over",UI.RED,2.4); over_yet()
		elif h.fuel<16.0 and h.tank_t<=0.0 and not h.filling: ui_of(h).toast("Fuel low · pit lane after the start"); h.tank_t=12.0
func place_cars(dt:float,ahead:=0.0): # ahead: time since the last whole step, so that movement is the same in every picture
	if podium!=null: return # the winners' cars stand beside the rostrum
	for c in cars:
		c.node.visible=c in field and (c.fade>.02 or c.player)
		if not (c in field): continue
		var at=c.prog+c.v*ahead; var side=c.x+c.lat*ahead
		var f=T.frame(at); var hf=T.frame(at+c.front).p.y-(.030 if c.radius==.34 else 0.0); var hr=T.frame(at-c.rear).p.y; var sl=(hf-hr)/(c.front+c.rear); c.node.position=f.p+f.r*side; c.node.position.y=hr+c.rear*sl+.02-.0006*side*side-.006; var yaw=-atan2(c.lat,maxf(c.v,6))*.85; c.dive=lerpf(c.dive,(0.013 if c.brake else -0.004 if c.throttle else 0.003) if c.v>4 else 0.0,.07); c.node.rotation=Vector3(-atan(sl),atan2(f.t.x,f.t.z)+yaw,0); c.body.rotation=Vector3(c.dive,0,-c.lat*.004); c.fwd=f.t
		c.spin=fmod(c.spin+c.v*dt/c.radius,TAU); for w in c.wheels: w.rotation=Vector3(c.spin,0,0)
		for w in c.fronts: w.basis=Basis(Vector3.UP,-c.steer*.38)*Basis(Vector3.RIGHT,c.spin)
		Garage.burn(c.tail,6.0 if c.brake else 2.2 if c.lamps_on else .7); c.fx.tick(dt,world.B,mode!="race" and mode!="finish" and mode!="count")
func update_camera(dt:float):
	if menulamp==null: menulamp=SpotLight3D.new(); menulamp.spot_range=30; menulamp.spot_angle=26; menulamp.light_color=Color(1,.96,.9); menulamp.light_specular=.6; add_child(menulamp)
	menulamp.visible=mode in ["menu","select"]; if menulamp.visible: menulamp.look_at_from_position(cars[0].node.position+(cam_pos-cars[0].node.position).rotated(Vector3.UP,.7)*1.3+Vector3(0,3.5,0),cars[0].node.position+Vector3(0,.5,0)); menulamp.light_energy=9.0*(.35 if world.B.night else 1.0)
	if not two or mode in ["menu","select","boot","results"]:
		aim(dt,cars[0]); see([[cam_pos,cam.fov]]); return
	aim(dt,cars[0])
	var one={"off":cam_off,"init":chase_init,"pos":cam_pos,"mode":cam_mode,"shake":shake,"cam":cam}
	put_eye(eye2)
	aim(dt,cars[SECOND])
	eye2={"off":cam_off,"init":chase_init,"pos":cam_pos,"mode":cam_mode,"shake":shake,"cam":cam}
	put_eye(one)
	halves[0].cam.global_transform=cam.global_transform; halves[0].cam.fov=cam.fov
	see([])
func put_eye(e:Dictionary): cam_off=e.off; chase_init=e.init; cam_pos=e.pos; cam_mode=e.mode; shake=e.shake; cam=e.cam
func see(_x): # tells the world where it is looked at from
	var E=[]
	for c in ([cam] if not two or halves.is_empty() or mode in ["menu","select","boot","results"] else [halves[0].cam,halves[1].cam]):
		var s=Vector2(get_window().size); if halves.size()>0 and c!=cam: s.y*=.5
		E.append([c.global_position,-c.global_basis.z,c.fov,s.x/maxf(1.0,s.y)])
	world.watch(E)
	if world.weather_mat: world.weather_mat.set_shader_parameter("travel",cars[0].fwd*cars[0].v if mode!="paused" else Vector3.ZERO)
func aim(dt:float,p:Car):
	var m=p.node.position; var look:Vector3
	if podium!=null and podium.on: podium.look(cam,dt); cam_pos=cam.position; return
	if mode=="menu" or mode=="results" or mode=="select" or mode=="boot":
		attract+=dt; var a=attract*.16+2.2; var t=m+Vector3(sin(a)*7.2,1.05+sin(attract*.3)*.35,cos(a)*7.2); cam_pos=cam_pos.lerp(t,1-exp(-dt*3)) if cam_init else t; cam_init=true; look=m+Vector3(0,.6,0); cam.fov=lerpf(cam.fov,36,.05)
	elif cam_mode==1:
		cam_pos=m+Vector3(p.fwd.x*1.3,1.02+p.fwd.y*1.3,p.fwd.z*1.3); var ry=p.node.rotation.y; look=m+Vector3(sin(ry)*20,1+p.fwd.y*20,cos(ry)*20); cam.fov=lerpf(cam.fov,66+p.v/TURBO_TOP*12,.1)
	else:
		var back=5.6+p.v*.014; var up=1.62+p.v*.003; var t=Vector3(-p.fwd.x*back,up-p.fwd.y*back,-p.fwd.z*back); if not chase_init: cam_off=t; chase_init=true
		cam_off=cam_off.lerp(t,1-exp(-dt*6)); cam_pos=m+cam_off; look=m+Vector3(p.fwd.x*9,.95+p.fwd.y*9,p.fwd.z*9); cam.fov=lerpf(cam.fov,56+p.v/TURBO_TOP*20,.08)
	var q=cam_pos
	if shake>0: var s=shake*.25; q+=Vector3(randf()-.5,randf()-.5,0)*s; shake=maxf(0,shake-dt*1.5)
	if p.offroad and p.v>12 and mode=="race": q.y+=(randf()-.5)*.06
	cam.look_at_from_position(q,look)
	if p.seat==1: return
	var near_stand=absf(fposmod(p.prog-55.0+T.L*.5,T.L)-T.L*.5)<110.0; var joy=0.0 if not near_stand or mode in ["menu","select"] else (1.0 if mode=="finish" or p.done or p.lap_idx>=LAPS-1 else .6)
	if joy!=cheer_now: cheer_now=joy; world.cheer(joy)
	var racing=(mode=="race" or mode=="count" or mode=="finish") and cam_mode==0 and not two; var iv=cam.global_transform.affine_inverse(); var dp=-(iv*m).z
	for c in field:
		if c.player: continue
		var want=1.0; if racing: var l=iv*c.node.position; var d=-l.z; if d<dp-2.4 and d>-3 and absf(l.x)<1.25+.75*clampf(d/dp,0,1): want=0.0
		var nf=clampf(c.fade+(1.0 if want>0 else -1.0)*dt*7,0,1); if nf!=c.fade: c.fade=nf; c.node.visible=nf>.02; for mi in c.node.get_child(0).get_children()+c.plates: mi.transparency=1.0-nf
var acc:=0.0; var frames:=0
func _process(dt:float):
	if mode=="boot" or T==null: return
	adapt(dt)
	Test.tick(self,dt); var d=minf(dt,.05)
	if mode!="paused":
		acc+=d; var n=0
		while acc>=1.0/120 and n<8: step(1.0/120); acc-=1.0/120; n+=1
		world.side.step(d,[cam_pos] if not two else [cars[0].node.position,cars[SECOND].node.position])
		place_cars(d,0.0 if args.has("--nosmooth") else acc); update_camera(d)
		if finish_wait>0: finish_wait-=d; if finish_wait<=0: show_results()
	if get_window().current_screen!=paced_for: pace() # moved to another screen
	ui.tick(d)
	if two and ui2: ui2.tick(d)
func play(n:String,loop:bool,vol:float,from:=0.0): player.quiet(); var s:AudioStreamMP3=load("res://assets/audio/"+n+".mp3"); s.loop=loop; music.stream=s; music.volume_db=linear_to_db(vol); music.play(from); music.set_meta("n",n)
func to_menu():
	if career and mode in ["paused","race","count","finish"]: career.healths=before.duplicate(true) # an abandoned race does not count
	career=null; note=""; mode="menu"; cam_init=false; solo=false; field=cars; leave_podium(); split(false); sfx.off()
	if world.T.d.get("index",0)<0: selected=0
	if cars[0].prog<-4000.0 or cars[1].prog<-4000.0: reset_cars()
	play("01. title screen",true,.7); ui.show_screen("menu"); ui.lights=-1
func start_race():
	leave_podium(); field=[cars[0]] if solo else cars; set_two(drivers_n==2 and not solo and not demo)
	burn=44.0; thirst=burn/maxf(20.0,T.L/52.0)/.95
	reset_cars(); world.side.reset(); split(two); place_cars(0); race_t=0; count_t=3.6; last_lit=0; chase_init=false; finish_wait=0; ui.race_start(); mode="race" if demo else "count"; ui.lights=-1 if demo else 0; sfx.on(); player.race(selected)
	eye2={"off":Vector3.ZERO,"init":false,"pos":Vector3.ZERO,"mode":cam_mode,"shake":0.0,"cam":halves[1].cam if two else cam}
	if two: ui2.race_start(); ui2.lights=ui.lights
	for q in drivers: q.mouse_x=0.0; q.down={}
	mouse_grab(true)
var drivers_n:=1
func mouse_grab(on:bool): # the pointer stays in the window while the mouse steers
	var want=Input.MOUSE_MODE_CAPTURED if on and not Test.active and drivers.slice(0,drivers_n).any(func(q): return q.method==1) else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode!=want: Input.mouse_mode=want
var paused_at:=0.0
func pause():
	if mode!="race" and mode!="count": return
	paused_from=mode; mode="paused"; sfx.off(); paused_at=music.get_playback_position() if music.playing else 0.0
	mouse_grab(false); split(false); ui.show_screen("pause"); play("10",true,.5)
func resume():
	if mode!="paused": return
	mode=paused_from; split(two); ui.show_screen(""); sfx.on(); player.race(selected,paused_at); mouse_grab(true)
# ---------- two players: the screen in halves, one above the other ----------
func split(on:bool):
	if on and halves.is_empty():
		var cl=CanvasLayer.new()
		cl.layer=-1
		add_child(cl)
		for i in 2:
			var box=SubViewportContainer.new()
			cl.add_child(box)
			var vp=SubViewport.new()
			vp.handle_input_locally=false
			vp.positional_shadow_atlas_size=2048
			box.add_child(vp)
			var c=Camera3D.new()
			c.near=.12
			c.far=4200
			c.cull_mask=0xfffff^(1<<(11-i)) # the other one's rain stays out of sight
			vp.add_child(c)
			c.current=true
			halves.append({"box":box,"vp":vp,"cam":c})
		ui2=UI.new()
		ui2.game=self
		ui2.seat=1
		ui.get_parent().add_child(ui2)
	for h in halves:
		h.box.visible=on
		h.vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	get_viewport().disable_3d=on
	if ui2: ui2.visible=on; ui2.show_screen("" if on else "off")
	ui.half(0 if on else -1)
	if ui2 and on: ui2.half(1)
	if on: fit_halves()
	if world: world.double_weather(on)
func fit_halves():
	var px=Vector2(get_window().size)
	var cv=get_viewport().get_visible_rect().size
	var main=get_viewport()
	for i in 2:
		var h=halves[i]
		var want=Vector2i(int(px.x),int(px.y*.5)-1)
		if h.vp.size!=want: h.vp.size=want
		h.box.size=Vector2(want)
		h.box.scale=cv/px
		h.box.position=Vector2(0,cv.y*.5*i+(1.0 if i else 0.0))
		h.vp.msaa_3d=main.msaa_3d
		h.vp.scaling_3d_mode=main.scaling_3d_mode
		h.vp.scaling_3d_scale=main.scaling_3d_scale
		h.vp.fsr_sharpness=main.fsr_sharpness
		h.vp.screen_space_aa=main.screen_space_aa
		h.vp.mesh_lod_threshold=main.mesh_lod_threshold*1.6
func views()->Array: return halves.map(func(h): return h.vp) if get_viewport().disable_3d and halves.size()>0 else [get_viewport()]
# ---------- after the race ----------
func show_results():
	mode="results"; sfx.off(); mouse_grab(false); note_lap()
	if solo: practice_over(); return
	var order=standings().filter(func(c): return not c.out)
	if career: career.finish(order.map(func(c): return c.id)); store()
	split(false); save_state(); play("11" if order.size()>0 and order[0].player else "08",true,.7)
	podium=Podium.new(); add_child(podium); podium.setup(self,order.slice(0,3)); ui.show_screen("rostrum")
func leave_podium():
	if podium==null: return
	podium.queue_free()
	podium=null
	cam_init=false
	for c in cars: c.node.visible=c in field
func to_results(): leave_podium(); mode="results"; ui.show_screen("results")
func to_table(): ui.show_screen("table")
func _input(e):
	if e is InputEventMouseMotion and mode in ["race","count"]:
		for q in drivers.slice(0,drivers_n): q.turned(e.relative.x,get_window().size.x)
	var k=Controls.menu_key(e)
	if k!=0: # gamepad buttons work in all menus, and Start pauses
		if mode in ["race","count"]:
			if k==KEY_P: pause()
		elif ui.screen!="" or mode=="paused":
			var ev=InputEventKey.new(); ev.keycode=k; ev.physical_keycode=k; ev.pressed=true; ev.set_meta("pad",true); Input.parse_input_event(ev)
func _unhandled_key_input(e):
	if not e.pressed or e.echo: return
	if e.physical_keycode==KEY_ESCAPE and e.shift_pressed: bye(); return
	if editor!=null and editor.visible: return
	match e.physical_keycode:
		KEY_ESCAPE,KEY_P:
			if mode=="paused": resume()
			elif solo and mode in ["race","count"] and e.physical_keycode==KEY_ESCAPE: practice_over()
			else: pause()
		KEY_C: cam_mode=1-cam_mode; chase_init=false
		KEY_M: muted=not muted; AudioServer.set_bus_mute(0,muted); ui.flash("Sound off" if muted else "Sound on",UI.TEXT,.7)
		KEY_F11: get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
func save_state():
	if Test.active: return
	var c=ConfigFile.new()
	for q in [["paint",paint_idx],["paint2",paint2],["laps",laps],["circuit",clampi(selected,0,35)],["player",player.keep()],["drivers",[drivers[0].keep(),drivers[1].keep()]],["players",drivers_n],["own",own],["rival",rival],["picture",picture],["quality3",good]]: c.set_value("g",q[0],q[1])
	c.save("user://save.cfg")
func load_state():
	var c=ConfigFile.new()
	if c.load("user://save.cfg")!=OK: return
	paint_idx=clampi(c.get_value("g","paint",1),0,PAINTS.size()-1)
	laps=c.get_value("g","laps",{})
	if c.has_section_key("g","lap") and laps.is_empty(): laps[10]=c.get_value("g","lap") # from the first test version
	if not Test.wanted(): selected=clampi(c.get_value("g","circuit",10),0,35)
	player.take(c.get_value("g","player",{"disc":maxi(-2,c.get_value("g","disc",-1))}))
	if Test.wanted(): return
	paint2=clampi(c.get_value("g","paint2",3),0,PAINTS.size()-1)
	var dr=c.get_value("g","drivers",[])
	for i in dr.size(): drivers[i].take(dr[i])
	drivers_n=clampi(c.get_value("g","players",1),1,2)
	own=c.get_value("g","own",false)
	rival=clampf(c.get_value("g","rival",1.02),.84,1.30)
	picture=clampi(c.get_value("g","picture",1),0,2)
	good=c.get_value("g","quality3",{})
# keeps the drive smooth. While driving only the resolution changes, in small steps. How edges are smoothed (the costliest part)
# changes between races only, because the graphics chip then has to prepare everything anew, and that would stop the picture.
const SCALES=[1.0,.9,.8,.72,.64,.56,.5] # share of the resolution
# edges: 0 the finest, softest shadows; 1 half of that; 2 smoothed afterwards, a little less grass
var good:={} # per window size: [edges, step] that ran smoothly
var level:=0
var edges:=0
var tier:int:
	get: return edges
var ad_t:=0.0
var ad_n:=0
var ad_hold:=0.0
var ad_all:=0 # moments measured in this race, and how many of them were too slow
var ad_bad:=0
var ad_late:=0
var tried:={}
func size_key()->String: return "%d%s"%[get_window().size.x,"-2" if get_viewport().disable_3d else ""]
func gpu_ms()->float:
	var s=0.0
	for v in views(): s+=RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
	return s
func set_level(i:int):
	level=clampi(i,0,[6,6,2][picture])
	var vp=get_viewport()
	vp.scaling_3d_scale=clampf(2560.0/get_window().size.x,.6,1.0)*SCALES[level]
	if get_viewport().disable_3d: fit_halves()
	for v in views(): RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(),true)
	ad_hold=1.2
	ad_t=0.0
	ad_n=0
func set_edges(i:int):
	edges=clampi(i,[2,0,0][picture],[2,2,1][picture])
	var vp=get_viewport()
	vp.msaa_3d=[Viewport.MSAA_4X,Viewport.MSAA_2X,Viewport.MSAA_DISABLED][edges]
	vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_SMAA if edges==2 else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if edges==0 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	if world: world.thin_grass(1.0 if edges<2 else .75)
func first_guess()->Array: # graphics built into the processor start light, a separate card starts at the finest
	if RenderingServer.get_video_adapter_type()==RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: return [0,0]
	return [2,3 if get_viewport().disable_3d else 2]
func settle(): # at the start of a race
	if fixed_scale: return
	var q:Array=good.get(size_key(),first_guess()).duplicate()
	if ad_all>30:
		var up=[q[0],q[1]-1] if q[1]>0 else [q[0]-1,2]
		if q[1]>=4 and q[0]<2: q=[q[0]+1,q[1]-2] # the resolution had to go far down: rather save on the edges
		elif ad_bad*50<ad_all and up[0]>=0 and not tried.has(str(size_key(),up)): q=up # the last race was smooth throughout: one step finer, tried once an evening
	ad_all=0
	ad_bad=0
	tried[str(size_key(),q)]=true
	good[size_key()]=q
	set_edges(q[0])
	set_level(q[1])
func adapt(dt:float):
	if fixed_scale: return
	ad_hold-=dt
	if ad_hold>0.0: return
	ad_t+=dt
	ad_n+=1
	if dt>.0215: ad_late+=1
	if ad_t<1.0: return
	var ms=ad_t/ad_n*1000
	var late=float(ad_late)/ad_n
	ad_t=0
	ad_n=0
	ad_late=0
	if Engine.max_fps==0 and not args.has("--novsync"): # faster than the screen: it does not hold us back, so keep its pace ourselves
		var hz=DisplayServer.screen_get_refresh_rate(get_window().current_screen)
		if hz>20.0 and ms<930.0/hz: Engine.max_fps=roundi(hz)
	if mode!="race": return
	ad_all+=1
	if ms>17.4 or late>.06: ad_bad+=1
	if (ms>17.4 or late>[.04,.09,.20][picture]) and level<[6,6,2][picture]: # only pictures that really come late count: a chip that saves power is always busy
		set_level(level+(2 if ms>23.0 and level<4 else 1))
		good[size_key()]=[edges,level]
var fixed_scale:=false
# the soft dark patch under a car, darkest where the tyres touch the road (as in the existing game)
var blob_mat:StandardMaterial3D
func contact_shadow(n:Node3D)->MeshInstance3D:
	if blob_mat==null:
		var im=Image.create(96,192,true,Image.FORMAT_RGBA8)
		var box=func(p:Vector2,c:Vector2,h:Vector2,b:float)->float:
			var q=(p-c).abs()-h
			return 1.0-smoothstep(-b,b,maxf(q.x,q.y))
		for y in 192:
			for x in 96:
				var p=Vector2((x+.5)/32.0-1.5,(y+.5)/32.0-3.0)
				var a=.62*box.call(p,Vector2.ZERO,Vector2(.93,2.3),.28)
				a=1.0-(1.0-a)*(1.0-.4*box.call(p,Vector2.ZERO,Vector2(.8,2.1),.12))
				for wx in [-.92,.92]:
					for wz in [-1.29,1.35]: a=1.0-(1.0-a)*(1.0-.85*box.call(p,Vector2(wx,wz),Vector2(.14,.22),.09))
				im.set_pixel(x,y,Color(0,0,0,a))
		im.generate_mipmaps()
		blob_mat=StandardMaterial3D.new()
		blob_mat.albedo_texture=ImageTexture.create_from_image(im)
		blob_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		blob_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		blob_mat.disable_fog=true
	var q=MeshInstance3D.new()
	var pm=PlaneMesh.new()
	pm.size=Vector2(3,6)
	q.mesh=pm
	q.material_override=blob_mat
	q.position.y=.03
	q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(q)
	return q
# closing: stop the sound and take the scene down first, then end the program
var closing:=false
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST: bye()
func bye():
	if closing: return
	closing=true
	var tree=get_tree()
	set_process(false)
	set_physics_process(false)
	if music: music.stop()
	if sfx:
		sfx.off()
		for a in sfx.one: a.stop()
	for c in get_children():
		if c is Node3D: c.queue_free()
	ui.set_process(false)
	ui.get_parent().visible=false
	await tree.process_frame
	await tree.process_frame
	tree.quit()
var cheer_now:=0.0
var loading_i:=-1; var menulamp:SpotLight3D
# ---------- circuits ----------
func tracks_dir()->String: return "user://tracks_test" if Test.active else "user://tracks" # tests keep away from the player's own circuits
func own_file(i:int)->String: return tracks_dir()+"/t%02d.bin"%i
func info(i:int)->Dictionary: # what the menus show about a circuit; the player's own version when those are switched on
	if own and own_index().has(i): return own_index()[i]
	return index[clampi(i,0,index.size()-1)]
var own_list=null
func own_index()->Dictionary:
	if own_list==null:
		own_list={}
		for i in 36:
			var p=tracks_dir()+"/i%02d.bin"%i
			if FileAccess.file_exists(p) and FileAccess.file_exists(own_file(i)): own_list[i]=FileAccess.open(p,FileAccess.READ).get_var()
	return own_list
func load_circuit(i:int,file:=""): # file: a circuit from the track editor
	if file=="" and own and own_index().has(i): file=own_file(i)
	var key="%d|%s|%d"%[i,file,FileAccess.get_modified_time(file) if file!="" else 0]
	if key==loaded: return
	busy=true
	loading_i=i
	mode="boot"
	ui.show_screen("wait")
	ui.loading(true)
	ui.progress=0.0
	await get_tree().process_frame
	await get_tree().process_frame
	var t=Time.get_ticks_msec()
	leave_podium()
	if world:
		world.queue_free()
		world=null
		await get_tree().process_frame
	selected=i
	T=Track.new(i,file)
	world=World.new()
	add_child(world)
	cheer_now=0.0
	if cam==null: # some parts look at the camera while they are being built
		cam=Camera3D.new()
		add_child(cam)
	await world.build(T,func(x): ui.progress=x)
	loaded=key
	for c in cars: c.fx.new_circuit(world.B,world.noise_tex)
	if cars.size()>0:
		reset_cars()
		place_cars(0.0)
	busy=false
	print("circuit ",i," built in ",Time.get_ticks_msec()-t," ms")
	ui.loading(false)
# ---------- choosing a race ----------
func open_select(q:bool): # quick race: any circuit; else the season
	quick=q
	picked=-1
	note=""
	mode="select"
	if q:
		career=null
		ui.show_screen("select")
		play("02. World Map",true,.7)
		return
	if season==null or season.finished():
		new_season()
		return
	career=season
	ui.show_screen("season")
	play("02. World Map",true,.7)
func pick(c:int):
	picked=c
	note=""
	ui.show_screen("select")
func new_season(): # always starts in England
	season=Career.new()
	season.two=drivers_n==2
	season.name=drivers[0].name
	season.custom=own
	career=season
	quick=false
	store()
	carry_on()
func carry_on(): # to wherever the season stands
	career=season
	quick=false
	note=""
	if career.finished(): mode="select"; ui.show_screen("final"); return
	if career.any_red(): open_repair(); return
	if career.choosing(): open_map(); return
	selected_next=career.race()
	open_disc()
func open_map():
	if career.broke(): bankrupt(); return
	mode="select"
	note=""
	picked=-1
	ui.show_screen("map")
	play("02. World Map",true,.7)
func travel(): # EXIT on the map: on to the chosen country
	if picked<0:
		note="Choose a country first."
		return
	if not career.enter(picked):
		note="Not enough money for this trip."
		return
	store()
	selected_next=career.race()
	open_disc()
var selected_next:=-1
func open_disc():
	mode="select"
	if selected_next<0: selected_next=selected
	ui.show_screen("disc")
	player.paused=false
	player.listen(selected_next)
func go(): # from the CD player to the grid
	if busy: return
	var i=selected_next if selected_next>=0 else selected
	selected_next=-1
	player.quiet()
	music.stop()
	save_state()
	await load_circuit(i)
	selected=i
	save_state()
	before=career.healths.duplicate(true) if career else []
	start_race()
	settle()
func restart():
	if career: career.healths=before.duplicate(true) # the car as it was before this race
	start_race()
# ---------- wear and repairs ----------
func wear(p:Car,dt:float): # what a race does to the car
	if career==null or demo or mode!="race" or p.done: return
	career.sel=p.seat
	if p.turbo_on:
		career.hurt(Career.TURBO,dt*.0045)
		career.hurt(Career.ENGINE,dt*.0015)
	if p.manual and p.v>GEARS[p.gear]*1.02: career.hurt(Career.ENGINE,dt*.004) # over the limit
	if p.brake: career.hurt(Career.BRAKES,dt*.0035*p.v/50.0)
	if p.slip>.85: career.hurt(Career.TYRES,dt*.012)
	if p.offroad and p.v>12:
		career.hurt(Career.SUSPENSION,dt*.018)
		career.hurt(Career.TYRES,dt*.014)
	career.hurt(Career.TYRES,dt*.0007*p.v/50.0)
	career.hurt(Career.GEARBOX,dt*.0005)
func open_repair():
	mode="select"
	note=""
	career.sel=0
	ui.part=0
	ui.show_screen("repair")
	play("02. World Map",true,.45)
func fix(i:int):
	var m=career.repair(i)
	note=m if m!="" else "%s replaced."%Career.PARTS[i][0]
	if m=="":
		sfx.wrench()
		store()
func leave_repair():
	if career.any_red():
		note="All red parts have to be replaced first."
		return
	open_files(true,"after")
func ask_sponsor(): # when the red parts cannot be paid
	if career.sponsor():
		note="The sponsor has paid for the red parts. There will be no second time."
		sfx.wrench()
		store()
	else: bankrupt()
func store(): # the season is also kept without asking, so nothing is lost
	season=career
	if Test.active or career==null: return
	Career.write("auto",career.pack())
# ---------- file requester ----------
var files_back:="menu"
func open_files(saving:bool,from:String):
	files_back=from
	note=""
	mode="select"
	ui.naming=-1
	ui.show_screen("save" if saving else "load")
	ui.slot=-1
func save_game(slot:int,n:String):
	if n.strip_edges()=="":
		note="Type a name first."
		return
	career.name=n.strip_edges()
	var ok=true if Test.active else Career.write(slot,career.pack())
	store()
	note="Saved as \"%s\"."%career.name if ok else "Saving did not work: the file could not be written."
	if ok: back_from_files()
func load_game(slot:int):
	if slot<0: return
	var f=Career.files()
	if f[slot]==null: return
	season=Career.unpack(f[slot])
	career=season
	drivers_n=2 if season.two else 1
	own=season.custom
	store()
	carry_on()
func erase_game(slot:int):
	Career.write(slot,null)
	note="Slot %d is empty again."%(slot+1)
func back_from_files():
	match files_back:
		"after": carry_on()
		"season": open_select(false)
		_: to_menu()
func bankrupt():
	mode="select"
	career.over=true
	store()
	season=null
	ui.show_screen("bankrupt")
	play("07",true,.7)
func note_lap():
	if own and own_index().has(selected): return
	for h in humans():
		if is_finite(h.best) and h.best>0 and h.best<float(laps.get(selected,INF)): laps[selected]=h.best
# ---------- options ----------
func options_changed():
	if cars.size()>0: cars[0].name=drivers[0].name
	save_state()
func set_picture(i:int):
	picture=i
	good={}
	settle()
	save_state()
func set_own(on:bool):
	own=on
	own_list=null
	save_state()
# ---------- the track editor ----------
func open_editor():
	if editor==null:
		editor=Editor.new()
		editor.game=self
		ui.get_parent().add_child(editor)
	mode="select"
	sfx.off()
	ui.show_screen("off")
	editor.enter()
	play("02. World Map",true,.4)
func practice(file:String,i:int): # a drive alone on the circuit being edited
	editor.visible=false
	await load_circuit(i,file)
	solo=true
	career=null
	start_race()
	settle()
	ui.flash("Practice\nEsc returns to the editor",UI.TEXT,3.0)
func practice_over():
	solo=false
	field=cars
	mode="select"
	sfx.off()
	mouse_grab(false)
	split(false)
	reset_cars()
	open_editor()
func carry_on_final(): # after the 36th race there is nothing left to repair
	mode="select"
	ui.show_screen("final")
	play("06",true,.7)
	if career.drivers()[0]==0: play("11",true,.7)
