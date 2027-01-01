class_name Player extends Node
# The car's CD player and radio. Six racing tunes; the radio only finds weak stations, and is lost completely once the race starts.
const TUNES=["03","04","05","09","06","08"]
const STATIONS=[[88.4,"RADIO BLUE COAST","05",22.0],[91.7,"NORTH SEA NEWS","02. World Map",8.0],[95.2,"NIGHT DRIVE FM","09",31.0],[99.9,"THE BIG NOISE","03",40.0],[104.3,"RADIO SAHARA","04",55.0],[107.1,"GOLD & SILVER","06",12.0]]
var deck:AudioStreamPlayer
var hiss:AudioStreamPlayer
var radio:=false # which mode is on
var disc:=-1 # 0..5 a track, -1 the usual tune for the circuit, -2 sound effects only
var paused:=false
var filter:=false
var freq:=88.0
var station:=-1
var scanning:=false
func setup(d:AudioStreamPlayer):
	deck=d
	AudioServer.add_bus()
	var b=AudioServer.bus_count-1
	AudioServer.set_bus_name(b,"radio")
	var hp=AudioEffectHighPassFilter.new()
	hp.cutoff_hz=420
	AudioServer.add_bus_effect(b,hp)
	var lp=AudioEffectLowPassFilter.new()
	lp.cutoff_hz=2900
	AudioServer.add_bus_effect(b,lp)
	hiss=AudioStreamPlayer.new()
	add_child(hiss)
	var s:AudioStreamOggVorbis=load("res://assets/sfx/radio.ogg")
	s.loop=true
	hiss.stream=s
func put(n:String,vol:float,from:=0.0,bus:="Master"):
	var s:AudioStreamMP3=load("res://assets/audio/"+n+".mp3")
	s.loop=true
	deck.stream=s
	deck.bus=bus
	deck.volume_db=linear_to_db(vol)
	deck.stream_paused=false
	deck.play(from)
	deck.set_meta("n",n)
func quiet():
	scanning=false
	hiss.stop()
	deck.stream_paused=false
	deck.bus="Master"
func usual(circuit:int)->int: return circuit%4 # the tune this circuit always had
func listen(circuit:int): # in the menu, while choosing
	hiss.stop()
	if radio:
		deck.stop()
		tune()
	elif disc==-2: deck.stop()
	else: put(TUNES[disc if disc>=0 else usual(circuit)],.7)
	if paused: deck.stream_paused=true
func tune():
	hiss.volume_db=linear_to_db((.05 if filter else .16) if station>=0 else (.10 if filter else .26))
	if not hiss.playing: hiss.play()
	if station>=0: put(STATIONS[station][2],.30,STATIONS[station][3]+fmod(Time.get_ticks_msec()/1000.0,20.0),"radio")
	else: deck.stop()
	if paused:
		hiss.stop()
		deck.stream_paused=true
func scan():
	if not radio: return
	paused=false
	scanning=true
	station=-1
	tune()
func _process(dt):
	if not scanning: return
	var was=freq
	freq+=dt*5.5
	for i in STATIONS.size():
		if was<STATIONS[i][0] and freq>=STATIONS[i][0]:
			freq=STATIONS[i][0]
			station=i
			scanning=false
			tune()
			return
	if freq>108.0: freq=87.5
func race(circuit:int,from:=0.0): # what is heard while driving: a radio loses its reception, a paused disc stays silent
	quiet()
	if radio or paused or disc==-2:
		deck.stop()
		deck.set_meta("n","")
	else: put(TUNES[disc if disc>=0 else usual(circuit)],1.0,from)
func keep()->Dictionary: return {"radio":radio,"disc":disc,"filter":filter}
func take(d:Dictionary):
	radio=d.get("radio",false)
	disc=clampi(int(d.get("disc",-1)),-2,5)
	filter=d.get("filter",false)
