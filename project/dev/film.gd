extends Node
# Records film shots from the real game, together with Godot's --write-movie (see dev/film.sh).
# --film=NAME:KIND:PLACE:SECONDS[:SIDE[:CAR]];...   KIND: side front low crane road chase paint podium pit twin intro
# Prints at which frame every shot starts, so it can be cut out of the recording.
var g
var kind:=""
var t:=0.0
var long:=1.0
var side:=1.0
var spot:=Vector3.ZERO
var tint:=-1
var show=null
var star:=0 # number of the car in the picture
const PACK=[0,7,1,15,9,12,8,5,2,10,16,6,13,3,11,17,4,14,18,19] # place in the field -> car: the makes mixed
const SHOW=[1,3,18,20,16,21,23,2,12,6,19,22]
func _ready(): process_priority=1000
func begin(game,list:String):
	g=game
	g.get_viewport().scaling_3d_scale=1.0
	for k in 20: await get_tree().process_frame
	for q in list.split(";"):
		var s=q.split(":")
		star=int(s[5]) if s.size()>5 else 0
		await prepare(s[1],float(s[2]),float(s[4]) if s.size()>4 else 1.0)
		t=0.0; long=float(s[3]); tint=-1
		print("FILM ",s[0]," ",Engine.get_process_frames()," ",int(long*60))
		var pics=Array(g.args).filter(func(a): return a.begins_with("--pics="))
		if pics.size()>0: # only a picture, to look for good places
			for n in 20: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			g.get_viewport().get_texture().get_image().save_jpg("%s/%02d_%s.jpg"%[pics[0].substr(7),g.selected,s[0]],.9)
			continue
		while t<long: await get_tree().process_frame
		if show!=null: show.finish(); show=null
	kind=""
	set_process(false)
	g.bye()
func prepare(k:String,place:float,sd:float):
	kind=""; side=sd
	if place<1.0: place*=g.T.L # a share of the lap
	g.drivers_n=2 if k=="twin" else 1
	g.demo=not k in ["pit","twin"]; g.ui.visible=k in ["chase","pit","twin"]
	if k=="intro":
		g.to_menu(); g.ui.visible=false; g.coat(g.cars[0],13)
		var i=Intro.new(); i.quiet=true; i.hold=true; g.add_child(i); i.start(g); kind="paint0"
		show=i
		return
	if k=="paint":
		g.to_menu(); g.ui.visible=false; kind=k
		for n in 40: await get_tree().process_frame
		return
	g.cam_mode=0 if k in ["chase","pit","twin"] else 1
	g.start_race(); g.mode="race"; g.count_t=0.0; g.ui.lights=-1; g.coat(g.cars[0],13)
	if g.ui2: g.ui2.lights=-1
	if k=="podium":
		for c in g.cars: c.prog=g.T.L*3-c.id*9; c.lap_idx=2; c.best=41.0+c.id; c.v=0
		g.show_results(); g.ui.visible=false; kind=k
		for n in 30: await get_tree().process_frame
		return
	# the pack: some behind, some beside, a few ahead
	var gaps=[0,-9,-15,-23,-30,-38,-46,-55,-64,-73,26,35,44,53,-82,-92,64,75,-102,88]
	if k in ["chase","twin"]: gaps=[0,11,19,28,37,-9,-18,46,55,64,74,84,95,-27,-36,106,118,-45,60 if k=="chase" else 16,130]
	var v=0.0 if k=="pit" else 58.0
	for i in 20:
		var c=g.cars[PACK[i]]
		if star>0 and (c.id==star or i==0): c=g.cars[0 if c.id==star else star] # change places
		c.prog=place-v+gaps[i]; c.x=[0.0,2.9,-2.9][i%3]; c.v=v; c.w=INF; c.lap_idx=0 if k!="pit" else 1; c.fuel=80.0; c.pit_lap=99
	if k=="pit":
		var c=g.cars[0]; c.prog=60.0; c.x=Pits.side(g.T)*Pits.BOX; c.v=0.0; c.fuel=24.0; c.pit_lap=0
		for q in range(1,20): g.cars[q].prog=-60.0-q*17; g.cars[q].v=60.0
	if k=="twin": g.demo=true # the computer drives both
	if k=="road":
		var f=g.T.frame(place+70.0)
		spot=f.p+f.r*side*6.6+Vector3(0,.75,0)
	g.chase_init=false; kind=k
	for n in 60: await get_tree().process_frame
func _process(dt):
	if g==null: return
	g.music.volume_db=-80.0 # the music is added when cutting
	t+=dt
	if kind=="" or kind in ["chase","pit","twin","paint0"]: return
	var tall=get_window().size.y>get_window().size.x
	var c=g.cars[star]; var m:Vector3=c.node.position; var f:Vector3=c.fwd.normalized() if c.fwd.length()>.1 else -c.node.basis.z
	var r=f.cross(Vector3.UP).normalized()*side; var p=clampf(t/maxf(long,.01),0,1); var far=1.0
	var eye:Vector3; var look:Vector3; var wide=46.0 # degrees from top to bottom in a wide picture
	match kind:
		"side": eye=m+r*5.6+f*lerpf(-2.4,3.0,p)+Vector3.UP*lerpf(.75,1.0,p); look=m+f*lerpf(.2,.5,p)+Vector3.UP*.65; wide=48
		"front": eye=m+f*lerpf(8.5,6.2,p)+r*lerpf(2.6,1.5,p)+Vector3.UP*lerpf(1.0,.7,p); look=m+Vector3.UP*.75-f*2.0; wide=40
		"low": eye=m-f*lerpf(6.4,5.0,p)+r*lerpf(1.7,-.6,p)+Vector3.UP*.62; look=m+f*7.0+Vector3.UP*.9; wide=52
		"crane": eye=m-f*lerpf(9.0,17.0,p)+r*3.0+Vector3.UP*lerpf(2.6,8.5,p); look=m+f*12.0+Vector3.UP*.6; wide=52
		"road": eye=spot; look=m+Vector3.UP*.6; wide=36
		"paint":
			var a=.75+p*1.5; f=-c.node.global_basis.z
			eye=m+Vector3(sin(a)*6.4,1.15,cos(a)*6.4); look=m+Vector3.UP*.55; wide=40
			var n=int(t/.48)
			if n!=tint: tint=n; g.coat(c,SHOW[n%SHOW.size()])
		"podium":
			var P=g.podium; var a=lerpf(-.38,.22,p); var d=lerpf(8.2,6.0,p)
			eye=P.mid-P.out*cos(a)*d+P.along*sin(a)*d+Vector3.UP*1.7; look=P.mid+Vector3.UP*(1.95 if not tall else 1.9); wide=40
	if tall: wide=rad_to_deg(2.0*atan(tan(deg_to_rad(wide)*.5)*(16.0/9.0)*.60/(9.0/16.0)))
	g.cam.look_at_from_position(eye,look); g.cam.fov=minf(wide,84.0); g.cam_pos=eye; g.see([])
