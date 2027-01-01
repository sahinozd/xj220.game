extends SceneTree
# circuits 24 to 35 from the original sections (tools/original-tracks.json) -> data/tNN.bin; usage: -s dev/newtracks.gd -- 24 27
const DAY={"top":"#5d86b8","hor":"#cddbe6","gnd":"#56605c","sun":"#fff1d8","fog":[110.0,1300.0],"weather":"clear","grip":1.0,"wet":0.0}
const NIGHT={"top":"#0d1322","hor":"#2b3548","night":true,"lamps":true,"fog":[60.0,780.0]}
const LAND={
	"USA":{"sunDir":[0.35,0.5,-0.5],"tree":"coast","temp":24,"poles":true},
	"Canada":{"sunDir":[-0.4,0.45,0.4],"tree":"maple","temp":9,"poles":true},
	"Japan":{"sunDir":[0.4,0.55,0.35],"tree":"blossom","temp":18,"poles":true},
	"Greece":{"sunDir":[-0.35,0.6,-0.4],"tree":"rocky","temp":31}}
const LIST=[
	["USA",1,"Mesa Run","Semi-desert track with large expanses of rocky terrain. Watch for tumbleweed.",{"dunes":true,"tree":"palm","temp":37,"grip":0.95,"fog":[100.0,1250.0]}],
	["USA",2,"Blue Ridge Run","Large countryside course with pleasant weather conditions.",{}],
	["USA",3,"Midnight Interstate","Night combined with poor lighting make driving hazardous.",{"_night":true,"temp":15}],
	["Canada",1,"Timberline","Damp track due to recent rain. Watch out for felled trees on the track.",{"wet":0.6,"grip":0.9}],
	["Canada",2,"Maple Valley","A damp autumn track. Keep an eye out for puddles.",{"wet":0.7,"grip":0.88,"temp":7}],
	["Canada",3,"Lumberjack Pass","Autumn track with slippery sections. Watch for felled trees on the track.",{"weather":"rain","wet":1.0,"grip":0.82,"temp":5,"fog":[65.0,760.0]}],
	["Japan",1,"Hakone Hills","Hilly country track with bright weather conditions.",{}],
	["Japan",2,"Marshland Loop","Marsh track. Keep an eye out for water patches and marsh rivers.",{"wet":0.8,"grip":0.88,"temp":21}],
	["Japan",3,"Neon Nights","Night driving. Do not become distracted by advertisement signs.",{"_night":true,"temp":14}],
	["Greece",1,"Olympus Climb","A hilly and rocky course in good weather conditions.",{}],
	["Greece",2,"Meteora","A very rocky track. Avoid heavy rock formations.",{"temp":33}],
	["Greece",3,"Peloponnese Rough","Rough rocky terrain and natural tunnels.",{"weather":"wind","fog":[90.0,1100.0],"temp":27}]]
func _initialize():
	var J=JSON.parse_string(FileAccess.get_file_as_string("res://../tools/original-tracks.json"))
	for a in OS.get_cmdline_user_args():
		var i=int(a)
		var q=LIST[i-24]
		var env=DAY.duplicate(true)
		env.merge(LAND[q[0]],true)
		if q[4].has("_night"): env.merge(NIGHT,true)
		env.merge(q[4],true)
		env.erase("_night")
		var segs=null
		for t in J.tracks:
			if t.country==q[0] and int(t.track)==q[1]: segs=t.segs
		var d=Maker.pack(Maker.make({"name":q[2],"country":q[0],"note":q[3],"num":q[1],"index":i,"env":env,"segs":segs}))
		var path="res://data/t%02d.bin"%i
		for k in 2:
			var f=FileAccess.open_compressed(path,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
			f.store_var(d)
			f.close()
			if k==0:
				var T=Track.new(i)
				d.line_x=T.line_x
				d.line_sl=T.line_sl
				d.line_v=T.line_v
				# does the road come close to itself anywhere?
				var close=1e9
				for u in range(0,T.N,3):
					for w in range(u+30,T.N,3):
						if T.N-(w-u)<30: break
						close=minf(close,Vector2(T.px[u]-T.px[w],T.pz[u]-T.pz[w]).length())
				print("NEW %d %s %s: %.0f m, %d trees, %d houses, heights %.0f..%.0f, nearest other piece of road %.1f m"%[i,q[0],q[2],T.L,d.trees.size(),d.houses.size(),d.minY,d.maxY,close])
	quit()
