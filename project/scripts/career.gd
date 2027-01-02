class_name Career
# One season as in the original manual: it starts in England, visits every country once, three races each. Prize money and points for
# the first ten, a drivers' and a constructors' championship, damage, a repair shop and saved games.
const PARTS=[["Engine",3200],["Turbo",2400],["Gearbox",2600],["Brakes",1500],["Suspension",1900],["Steering",1700],["Tyres",900],["Bodywork",2100]]
enum {ENGINE,TURBO,GEARBOX,BRAKES,SUSPENSION,STEERING,TYRES,BODY}
const PRIZE=[20000,15000,12000,9000,7000,5500,4000,3000,2000,1000]
const POINTS=[20,15,12,10,8,6,4,3,2,1]
const COUNTRIES=["England","Switzerland","Egypt","France","Germany","Italy","Brazil","Australia","USA","Canada","Japan","Greece"]
const PLACE=[[52.4,-1.5],[46.9,8.2],[30.0,31.2],[47.4,0.7],[49.0,8.4],[43.8,11.2],[-22.9,-43.2],[-25.3,131.0],[36.1,-112.1],[46.8,-71.2],[35.2,139.0],[39.1,22.0]]
# team, car, colour in the tables, then the car's character: top speed, pull, cornering, cornering in the wet, fuel use
const TEAMS=[
	["Core","Jaguar XJ220","#c4c8cf",1.0,1.0,1.0,1.0,1.0],
	["Factory","Corvette ZR1","#e9b923",1.004,1.012,.972,.99,1.18],
	["Stuck","Porsche 959","#b3121f",.992,1.008,1.012,1.05,1.0],
	["Lorenzo","Bugatti EB110","#2e86c9",1.006,1.0,1.006,1.02,1.06],
	["Morello","Ferrari F40","#d01c1f",1.002,1.016,1.004,.93,1.0],
	["Kyle","Lamborghini Countach","#f2c12e",1.0,.996,.996,.99,1.12],
	["Regal","Aston Martin Virage","#1d4a32",.996,1.006,.994,1.01,1.08]] # not in the manual, but among the cars of the original
const TEAM_OF=[0, 2,2,2,6, 4,4,4,6, 3,3,3, 1,1,1, 5,5,5, 0,0] # by number on the car; 0 is the player
const SLOTS=8
const FILE="user://games.cfg"
var name:="Player"
var money:=10000
var at:=0 # the country the team is in
var next:=0 # the race to come there, 0..2; 3 = all done, time to travel
var done:=[] # countries completed
var healths:=[[1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0],[1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0]] # both players' cars
var sel:=0 # whose car is meant
var two:=false # two players, one team, one bank
var health:Array:
	get: return healths[sel]
	set(v): healths[sel]=v
var pts:={} # number on the car (0 = you) -> points
var races:=0
var won:=0
var last_prize:=0
var last_points:=0
var helped:=false # the sponsor pays for repairs once a season
var custom:=false # driven on the player's own tracks
var over:=false
# ---------- travelling ----------
func distance(a:int,b:int)->float: # kilometres as the crow flies
	var p=PLACE[a]
	var q=PLACE[b]
	var la=deg_to_rad(p[0])
	var lb=deg_to_rad(q[0])
	var h=pow(sin((lb-la)*.5),2)+cos(la)*cos(lb)*pow(sin(deg_to_rad(q[1]-p[1])*.5),2)
	return 12742.0*asin(sqrt(h))
func cost(c:int)->int: return 0 if c==at else int(round((800.0+distance(at,c)*.42)/50.0))*50
func choosing()->bool: return next>=3 and not finished()
func finished()->bool: return done.size()>=COUNTRIES.size()
func open(c:int)->bool: return not (c in done)
func broke()->bool: # no trip left that can be paid
	if not choosing(): return false
	for c in COUNTRIES.size(): if open(c) and cost(c)<=money: return false
	return true
func enter(c:int)->bool:
	if not open(c) or cost(c)>money: return false
	money-=cost(c)
	at=c
	next=0
	return true
func race()->int: return at*3+mini(next,2)
# ---------- after a race ----------
func finish(order:Array): # numbers in finishing order, those who dropped out left out
	last_prize=0
	last_points=0
	for i in mini(order.size(),POINTS.size()):
		pts[order[i]]=int(pts.get(order[i],0))+POINTS[i]
		if order[i]==0:
			last_prize+=PRIZE[i]
			last_points=POINTS[i]
		elif order[i]==18 and two: last_prize+=PRIZE[i] # the second player drives for the same bank
	money+=last_prize
	races+=1
	if order.size()>0 and (order[0]==0 or (two and order[0]==18)): won+=1
	next+=1
	if next>=3 and not (at in done): done.append(at)
func drivers()->Array: # all numbers, best first
	var n=range(20)
	n.sort_custom(func(a,b): return pts.get(a,0)>pts.get(b,0) if pts.get(a,0)!=pts.get(b,0) else a<b)
	return n
func team_points(t:int)->int:
	var s=0
	for i in 20: if TEAM_OF[i]==t: s+=int(pts.get(i,0))
	return s
func constructors()->Array:
	var n=range(TEAMS.size())
	n.sort_custom(func(a,b): return team_points(a)>team_points(b) if team_points(a)!=team_points(b) else a<b)
	return n
# ---------- the car ----------
static func state(h:float)->int: return 0 if h>.66 else (1 if h>.33 else 2) # green, orange, red
func hurt(part:int,x:float): health[part]=clampf(health[part]-x,0.0,1.0)
func crash(strength:float,r:RandomNumberGenerator): # strength 0..1
	hurt(BODY,.05+.16*strength)
	hurt([STEERING,SUSPENSION,TYRES][r.randi()%3],.04+.14*strength)
	if strength>.45: hurt([ENGINE,GEARBOX,TURBO,BRAKES][r.randi()%4],.03+.10*strength)
func factor(part:int,worn:float,red:float)->float: return [1.0,worn,red][state(health[part])]
func top()->float: return factor(ENGINE,.965,.88)*factor(BODY,.985,.95)
func pull()->float: return factor(ENGINE,.94,.80)*factor(GEARBOX,.94,.82)
func brakes()->float: return factor(BRAKES,.86,.62)
func grip()->float: return factor(TYRES,.94,.83)*factor(SUSPENSION,.965,.90)
func boost()->float: return factor(TURBO,.5,.0) # share of the turbo's extra push that is left
func drag()->float: return factor(STEERING,.05,.14) if state(health[STEERING])>0 else 0.0 # the wheel pulls to one side
func price(part:int)->int: return PARTS[part][1]
func reds()->Array: return range(PARTS.size()).filter(func(i): return state(health[i])==2)
func seats()->int: return 2 if two else 1
func any_red()->bool: return red_bill()>0
func red_bill()->int: # both cars together
	var s=0
	for q in seats(): for i in PARTS.size(): if state(healths[q][i])==2: s+=price(i)
	return s
func repair(part:int)->String: # "" when done, else why not
	if state(health[part])==0: return "%s is in good condition."%PARTS[part][0]
	if money<price(part): return "Not enough money for this part."
	money-=price(part)
	health[part]=1.0
	return ""
func sponsor()->bool: # pays what is missing for the red parts, once a season; false = bankrupt
	if red_bill()<=money: return true
	if helped: return false
	helped=true
	money=maxi(0,money-red_bill())
	for q in seats(): for i in PARTS.size(): if state(healths[q][i])==2: healths[q][i]=1.0
	return true
func advice()->String: # the financial adviser speaks
	if red_bill()>money: return "Your adviser: \"We cannot pay for the red parts.%s\""%("" if helped else " The sponsor will help, but only once.")
	if any_red(): return "Your adviser: \"The red parts have to be replaced before we can leave.\""
	if money<2500: return "Your adviser: \"Win something soon, or we walk home.\""
	if money<8000: return "Your adviser: \"Orange parts can wait. The next trip has to be paid too.\""
	if money>60000: return "Your adviser: \"We could drive to Australia and back. Twice.\""
	return "Your adviser: \"The books look healthy. Keep the car in one piece.\""
# ---------- saved games ----------
const KEEP=["name","money","at","next","done","healths","two","pts","races","won","helped","custom","over"]
func pack()->Dictionary:
	var d={"v":2,"date":Time.get_date_string_from_system()}
	for k in KEEP: d[k]=get(k)
	return d
static func unpack(d:Dictionary)->Career:
	var c=Career.new()
	for k in KEEP: if d.has(k): c.set(k,d[k])
	if d.has("health"): c.healths[0]=d.health.duplicate()
	if d.has("regions"): c.from_old(d)
	return c
func from_old(d:Dictionary): # a season saved before the world tour: countries already driven count as done, points are added up
	const WAS=["You","V. Kessler","R. Okada","M. Dubois","L. Bergström","A. Ferraro","B. Rahalo","H. Pescarolo","R. Dyson","T. Rosberg","M. Avory","P. Nielsien","M. Thackwell","R. Barclay","M. Price","J. Gee","D. Sullivan","B. Hatch","C. Moreau","S. Lindqvist"]
	next=0
	for c in d.regions:
		var r=d.regions[c]
		if int(r.get("best",0))>0 and not (c in done): done.append(c)
		for n in r.get("pts",{}):
			var i=WAS.find(n)
			if i>=0: pts[i]=int(pts.get(i,0))+int(r.pts[n])
	if d.regions.has(at) and int(d.regions[at].get("next",-1))>=0 and not (at in done): next=int(d.regions[at].next)
	elif at in done: next=3
static func files()->Array: # one entry per slot, null = EMPTY
	var f=ConfigFile.new()
	f.load(FILE)
	var out=[]
	for i in SLOTS: out.append(f.get_value("games",str(i)) if f.has_section_key("games",str(i)) else null)
	return out
static func write(slot,d): # d = null empties the slot
	var f=ConfigFile.new()
	f.load(FILE)
	f.set_value("games",str(slot),d)
	return f.save(FILE)==OK
static func auto()->Career:
	var f=ConfigFile.new()
	if f.load(FILE)!=OK: return null
	if not f.has_section_key("games","auto"): return null
	var d=f.get_value("games","auto")
	return unpack(d) if d is Dictionary and not d.get("over",false) else null
