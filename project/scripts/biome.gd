class_name Biome
# How each of the 36 circuits looks: sky, light, ground, plants and buildings. Weather, temperature and grip come from the circuit itself.
# sky file -> [x of the sun in the picture 0..1, height of the sun in degrees, has a visible sun]
const SKIES={
	"partly":[0.5949,47.99,true],
	"kloofendal_43d_clear_puresky":[0.600,43.1,true],
	"qwantani_noon_puresky":[0.600,49.7,true],
	"syferfontein_18d_clear_puresky":[0.600,18.5,true],
	"kloofendal_overcast_puresky":[0.5815,50.0,false],
	"snow_field_puresky":[0.6206,16.7,false],
	"kloppenheim_02_puresky":[0.5,35.0,false],
	"kloppenheim_07_puresky":[0.5991,38.1,false]}
static func of(T)->Dictionary:
	var e:Dictionary=T.d.env
	var land:String=T.d.country
	var w:String=e.weather
	var night:bool=e.get("night",false)
	var snow:bool=e.get("snow",false)
	var desert:bool=e.get("dunes",false)
	var far:float=e.fog[1]
	var b={"country":land,"weather":w,"night":night,"snow":snow,"desert":desert,"wet":float(e.get("wet",0.0)),"temp":int(e.temp),"coast":e.get("coast",false),"lamps":e.get("lamps",false)}
	b.red=desert and land in ["Australia","USA"]
	b.autumn={}
	# ---- sky and light ----
	b.sky="partly"
	b.sun=Color(1.0,0.955,0.88)
	b.sun_e=2.75
	b.ambient=1.5
	b.exposure=1.0
	b.fog_col=Color(0.62,0.70,0.80)
	b.fog=0.45/far
	b.sky_gain=1.0
	b.sky_tint=Color.WHITE
	b.sky_haze=0.0
	b.fog_e=0.7
	b.contrast=1.08
	b.sat=1.04
	if w=="clear" and land in ["Germany","Brazil"]: b.sky="kloofendal_43d_clear_puresky" if land=="Germany" else "partly"
	if desert: b.sky="qwantani_noon_puresky" if land=="Egypt" else "syferfontein_18d_clear_puresky"
	if snow and w in ["clear","wind"]: b.sky="kloofendal_43d_clear_puresky"
	if w=="rain":
		b.sky="kloofendal_overcast_puresky"
		b.sun_e=0.5
		b.sun=Color(0.92,0.96,1.0)
		b.ambient=1.5
		b.fog=0.95/far
		b.fog_col=Color(0.60,0.65,0.70)
		b.contrast=1.04
		b.sat=0.95
	if w=="fog":
		b.sky="kloofendal_overcast_puresky"
		b.sun_e=0.35
		b.sun=Color(0.95,0.97,1.0)
		b.ambient=1.5
		b.fog=0.0165
		b.fog_col=Color(0.66,0.69,0.71)
		b.sky_haze=1.0
		b.contrast=1.0
		b.sat=0.9
	if w=="snow":
		b.sky="snow_field_puresky"
		b.sun_e=0.45
		b.sun=Color(0.95,0.97,1.0)
		b.ambient=1.25
		b.fog=1.5/far
		b.fog_col=Color(0.74,0.78,0.83)
		b.sky_haze=0.45
	if w=="sand":
		b.sun_e=1.5
		b.sun=Color(1.0,0.80,0.52)
		b.fog=2.6/far
		b.fog_col=Color(0.80,0.60,0.36) if land=="Egypt" else Color(0.74,0.46,0.28)
		b.sky_tint=Color(1.0,0.80,0.55)
		b.sky_haze=0.9
		b.ambient=1.35
	elif desert:
		b.sun=Color(1.0,0.93,0.80) if land=="Egypt" else Color(1.0,0.84,0.62)
		b.sun_e=2.9
		b.fog_col=Color(0.80,0.74,0.64) if land=="Egypt" else Color(0.78,0.66,0.56)
		b.fog=0.55/far
	if land=="Brazil" and w=="clear": b.fog=0.8/far
	if night:
		b.sky="kloppenheim_07_puresky"
		b.sun=Color(0.62,0.72,1.0)
		b.sun_e=0.34
		b.ambient=0.9
		b.exposure=1.35
		b.fog_col=Color(0.055,0.065,0.09)
		b.fog_e=1.0
		b.fog=(1.6 if w=="snow" else 1.2)/far
		b.sky_haze=0.35
		b.sky_gain=0.16
	var s=e.sunDir
	b.az=Vector3(s[0],0,s[2]).normalized()
	b.elev=clampf(SKIES[b.sky][1],14.0,62.0)
	if not SKIES[b.sky][2]: b.elev=50.0
	# ---- ground ----
	b.kind="green"
	b.grass=1.0 # how thick the grass stands
	b.tone=Vector3(1,1,1)
	if snow:
		b.kind="snow"
		b.grass=0.10
	elif desert:
		b.kind="sand"
		b.grass=0.16 if land=="Egypt" else 0.42
	elif land=="Brazil": b.tone=Vector3(0.80,1.0,0.72)
	elif land=="England": b.tone=Vector3(0.98,1.04,0.90)
	elif land=="Germany": b.tone=Vector3(0.90,1.0,0.86)
	elif land=="Italy": b.tone=Vector3(1.12,1.0,0.78)
	elif land=="Canada":
		b.tone=Vector3(1.22,0.98,0.66)
		b.grass=0.8
	elif land=="Greece":
		b.tone=Vector3(1.42,1.12,0.70)
		b.grass=0.5
	elif land=="Japan": b.tone=Vector3(0.92,1.06,0.80)
	elif land=="USA": b.tone=Vector3(1.10,1.02,0.76)
	b.grass_col=Vector3(1.0,1.0,1.0)
	if snow: b.grass_col=Vector3(1.55,1.18,0.95)
	if desert: b.grass_col=Vector3(1.9,1.35,0.80) if b.red else Vector3(1.5,1.22,0.72)
	b.fields=not snow and not desert and not (land in ["Brazil","Canada","Greece","Japan"])
	# ---- trees: name -> [kind of tree, size] ----
	b.trees={"conifer":[["fir_a",0.82],["fir_b",0.95],["fir_c",0.9]],"broadleaf":[["jacaranda",0.62],["small_a",1.9],["small_b",1.75],["jacaranda",0.5]],"blossom":[["small_a",1.55],["small_b",1.35],["jacaranda",0.42]],"bush":[["small_c",0.62],["island",0.85]]}
	b.trees.snowpine=b.trees.conifer
	b.trees.palm=[["datepalm",1.0],["arabpalm",1.0],["datepalm",0.85]]
	b.trees.scrub=[["small_c",0.40],["island",0.45]]
	b.wild={"conifer":0.35,"broadleaf":0.65}
	b.woods=34000
	b.hedges=land in ["England","France","Germany"]
	b.leaf=Color(1,1,1)
	b.blossom=land in ["France","Japan"]
	if snow:
		b.wild={"conifer":1.0}
		b.trees.broadleaf=b.trees.conifer
		b.trees.bush=[["fir_c",0.32],["fir_a",0.28]]
	elif desert:
		b.woods=0
		if b.red:
			b.trees.palm=[["island",1.35],["small_b",1.5],["island",1.1],["jacaranda",0.45]]
			b.wild={"scrub":1.0}
			b.woods=5200
			b.leaf=Color(1.05,0.95,0.80)
		else:
			b.wild={"scrub":0.75,"palm":0.25}
			b.woods=1500
	elif land=="Brazil":
		b.trees.conifer=[["coconut",1.0],["coconut",1.15],["jacaranda",0.75]]
		b.trees.bush=[["banana",1.7],["small_c",0.7],["banana",1.4]]
		b.trees.blossom=[["jacaranda",0.62],["small_a",1.7],["coconut",1.0]]
		b.trees.palm=[["coconut",1.0]]
		b.wild={"broadleaf":0.62,"palm":0.20,"bush":0.18}
		b.woods=42000
		b.leaf=Color(0.82,1.0,0.74)
	elif land=="Italy":
		b.wild={"broadleaf":0.72,"conifer":0.28}
		b.woods=22000
	elif land=="Canada":
		b.wild={"broadleaf":0.5,"conifer":0.5}
		b.woods=42000
		b.autumn={"jacaranda":Color(1.75,0.80,0.42),"small_a":Color(1.95,0.62,0.38),"small_b":Color(1.70,1.15,0.40),"small_c":Color(1.5,0.8,0.5)}
	elif land=="Japan":
		b.wild={"conifer":0.62,"broadleaf":0.38}
		b.woods=38000
	elif land=="Greece":
		b.trees.broadleaf=[["small_a",1.5],["small_b",1.35],["island",1.1]]
		b.trees.conifer=[["fir_b",0.62],["small_b",1.2]]
		b.wild={"broadleaf":0.45,"scrub":0.4,"conifer":0.15}
		b.woods=9000
		b.leaf=Color(0.98,0.95,0.80)
	# ---- buildings, in groups as they stand together ----
	var french=[["farm"],["cottage","barn"],["troyes8","ba987b3d4a1e4b96822048f5cc32c4ec"],["chapel","thatched","barn"],["ba987b3d4a1e4b96822048f5cc32c4ec","barn","thatched"],["cottage","7cc11da859b94699b2151d68b7700e09","thatched"],["farm"],["b75d4fbbee614c4898ee5214b9fd04aa","barn","thatched"]]
	b.houses={
		"England":[["lavenham","cottage"],["farm"],["cottage","barn"],["church"],["lavenham","thatched","cottage"],["ba987b3d4a1e4b96822048f5cc32c4ec","barn"],["cottage","lavenham","shed"],["thatched","barn"]],
		"Switzerland":[["chalet","woodhouse"],["woodhouse","barn"],["chalet","chalet"],["church"],["chalet","shed"],["woodhouse","chalet","barn"]],
		"France":french,
		"Germany":[["troyes8","troyes2"],["cottage","barn"],["church"],["lavenham","troyes2","barn"],["farm"],["chalet","cottage","shed"]],
		"Italy":[["ba987b3d4a1e4b96822048f5cc32c4ec","barn"],["chapel"],["farm"],["b75d4fbbee614c4898ee5214b9fd04aa","cottage","shed"],["7cc11da859b94699b2151d68b7700e09","ba987b3d4a1e4b96822048f5cc32c4ec"]],
		"Brazil":[["shed","woodhouse"],["cottage","shed"],["farm"],["chapel","shed"],["woodhouse","shed","shed"]],
		"Egypt":[["desert1","ruin"],["desert2"],["temple"],["ruin","desert1"],["desert2"],["desert1","desert1"]],
		"Australia":[["shed","woodhouse"],["shed"],["woodhouse","shed"],["farm"],["shed","shed"]],
		"USA":[["farm"],["woodhouse","shed"],["shed","barn"],["church"],["woodhouse","barn","shed"],["woodhouse"]],
		"Canada":[["chalet","woodhouse"],["woodhouse","shed"],["church"],["chalet","shed"],["woodhouse","chalet"]],
		"Japan":[["woodhouse","shed"],["chalet"],["woodhouse","woodhouse"],["shed","woodhouse"],["farm"]],
		"Greece":[["desert2"],["chapel"],["ruin","desert1"],["desert1","desert1"],["temple"],["desert2","ruin"]]}[land]
	if snow and land=="France": b.houses=[["chalet","barn"],["cottage","barn"],["woodhouse","chalet"],["farm"],["chapel","cottage"]]
	if snow and land=="Italy": b.houses=[["chalet","woodhouse"],["chapel"],["ba987b3d4a1e4b96822048f5cc32c4ec","barn"],["chalet","shed"],["church"]]
	return b
