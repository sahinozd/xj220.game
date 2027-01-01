class_name Sfx extends Node
# the engine keeps the existing recipe (V12 fundamental, fifth, sub-octave, detuned harmonic); tyres, gravel, crashes, crowd and turbo are recordings
var gen:=[]; const LAY=[[1.0,1.0],[1.5,.45],[.5,.55],[2.01,.16]]; var one:=[]; var bus:int; var loops:={}; var vol:={}; var lib:={}; var running:=false; var was_boost:=false; var boost:=0.0
func wav(n:int,rate:int,loop:bool,f:Callable)->AudioStreamWAV:
	var b=PackedByteArray(); b.resize(n*2); for i in n: b.encode_s16(i*2,int(clampf(f.call(i,float(i)/rate),-1,1)*32000))
	var s=AudioStreamWAV.new(); s.format=AudioStreamWAV.FORMAT_16_BITS; s.mix_rate=rate; s.data=b; if loop: s.loop_mode=AudioStreamWAV.LOOP_FORWARD; s.loop_end=n
	return s
func _ready():
	AudioServer.add_bus(); bus=AudioServer.bus_count-1; AudioServer.set_bus_name(bus,"eng"); var ds=AudioEffectDistortion.new(); ds.mode=AudioEffectDistortion.MODE_ATAN; ds.drive=.25; ds.post_gain=-3; AudioServer.add_bus_effect(bus,ds); var lp=AudioEffectLowPassFilter.new(); lp.cutoff_hz=2600; AudioServer.add_bus_effect(bus,lp)
	var eng=wav(2205,22050,true,func(i,t): var p=t*100.0; return .5*sin(TAU*p)+.28*sin(TAU*2*p+.4)+.2*sin(TAU*3*p+1.1)+.14*sin(TAU*6*p)+.08*sin(TAU*9*p+.7))
	for l in LAY: var a=AudioStreamPlayer.new(); a.stream=eng; a.bus="eng"; a.volume_db=-80; add_child(a); gen.append(a)
	for n in ["skid","gravel","rumble","rain","wind","roar","spool"]:
		var s:AudioStreamOggVorbis=load("res://assets/sfx/%s.ogg"%n)
		s.loop=true
		var a=AudioStreamPlayer.new()
		a.stream=s
		a.volume_db=-80
		add_child(a)
		loops[n]=a
		vol[n]=0.0
	for n in ["crash","bump","scrape","finish","lap","blowoff","wrench","radio","tune"]: lib[n]=load("res://assets/sfx/%s.ogg"%n)
	for i in 8: var a=AudioStreamPlayer.new(); add_child(a); one.append(a)
func shot(s,v:float,pitch:=1.0):
	for a in one:
		if not a.playing:
			a.stream=s
			a.volume_db=linear_to_db(v)
			a.pitch_scale=pitch
			a.play()
			return
func crash(v:float): # into the rail, 0..1
	if quiet: return
	shot(lib.crash,clampf(.35+.65*v,.3,1.0),randf_range(.9,1.12))
func bump(v:float): # against another car
	if quiet: return
	shot(lib.bump,clampf(.35+.6*v,.3,.95),randf_range(.88,1.18))
	if v>.45: shot(lib.scrape,.5*v,randf_range(.9,1.15))
func pole(v:float): # a plastic pole against the bumper
	if quiet: return
	shot(lib.bump,.22+.35*v,randf_range(1.9,2.4))
func beep(f,d): shot(wav(int(d*22050),22050,false,func(i,t): return (1.0 if sin(TAU*f*t)>0 else -1.0)*.8*minf(1,(d-t)*30)),.22)
func lap(): shot(lib.lap,.75)
func finish(): shot(lib.finish,.95)
func wrench(): shot(lib.wrench,.7,randf_range(.92,1.08))
func on():
	running=true
	for a in gen: a.play()
	for n in loops: loops[n].play(randf()*loops[n].stream.get_length())
func off():
	running=false
	for a in gen: a.stop()
	for n in loops:
		loops[n].stop()
		vol[n]=0.0
		loops[n].volume_db=-80
	was_boost=false
	boost=0.0
var quiet:=false # set by the fast race test only
func set_loop(n:String,v:float,pitch:=1.0,quick:=.12):
	vol[n]=lerpf(vol[n],v,quick)
	loops[n].volume_db=linear_to_db(maxf(.0001,vol[n]))
	loops[n].pitch_scale=lerpf(loops[n].pitch_scale,clampf(pitch,.2,3.0),.15)
func engine(rpm:float,load:float,c=null,B:Dictionary={}): # c = the car, B = surroundings
	if quiet: return
	var f=(38+rpm*140)/100.0; for i in 4: gen[i].pitch_scale=lerpf(gen[i].pitch_scale,f*LAY[i][0],.2); gen[i].volume_db=linear_to_db(LAY[i][1]*(.17+load*.16))
	AudioServer.get_bus_effect(bus,1).cutoff_hz=1400+load*1800+rpm*800
	if c==null: return
	var v=clampf(c.v/76.0,0,1.2)
	# tyres: a rising squeal when the car slides, softer on wet or loose ground
	var slide=smoothstep(.80,1.0,c.slip)*smoothstep(14.0,30.0,c.v)
	if c.brake and c.v>18.0: slide=maxf(slide,.42*smoothstep(18.0,45.0,c.v))
	if c.offroad: slide=0.0
	slide*=1.0-.75*float(B.get("wet",0.0))
	if B.get("snow",false): slide*=.25
	set_loop("skid",slide*.55,.78+.34*v+.10*slide,.16)
	# beside the asphalt: stones rattling underneath and a deep rumble
	var loose=smoothstep(3.0,20.0,c.v) if c.offroad else 0.0
	var soft=.45 if B.get("snow",false) or B.get("desert",false) else 1.0
	set_loop("gravel",loose*(.35+.6*v)*soft,.75+.75*v,.2)
	set_loop("rumble",loose*(.40+.45*v),.65+.7*v,.2)
	set_loop("wind",.02+.30*v*v+(.18 if B.get("weather","") in ["wind","sand"] else 0.0),.8+.5*v)
	set_loop("rain",.30 if B.get("weather","")=="rain" else 0.0,1.0)
	# turbo: the whistle climbs as it spools up, the flame roars, and lifting off lets the pressure escape
	boost=move_toward(boost,1.0 if c.turbo_on else 0.0,.014 if c.turbo_on else .03)
	set_loop("spool",.20*boost*boost+.018*load*rpm,.45+.75*boost+.25*rpm,.25)
	set_loop("roar",.62*boost if c.turbo_on else 0.0,.85+.3*rpm,.3)
	if was_boost and not c.turbo_on and boost>.35: shot(lib.blowoff,.55,randf_range(.92,1.08))
	was_boost=c.turbo_on
