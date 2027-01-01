class_name Editor extends UI
# The track editor: a circuit is a row of road sections of 20 metres, each with a bend and a gradient. The first sections with the
# start and the pits are fixed. The way back from the last section to the start is found by itself (dashed on the map).
const FIXED=4
const FREE=8 # objects only from here on: before it lie the pits and the stand
const APART=48.0 # metres between two pieces of road
const THINGS=[["board","Advertising board"],["house","House"],["trees","Group of trees"],["bush","Bushes"],["rock","Rock"],["boulder","Large rock"]]
const BACK=6 # straight sections in front of the line, for the starting grid
static var recipes=[]
var choosing:=true
var idx:=0
var segs:=[]
var things:=[] # [kind, section, side]
var ship:=false
var words:=""
var at:=0
var obj:=0
var zoom:=1.0
var mid:=Vector2.ZERO
var closing:=[] # the sections that lead back to the start
var used:=0 # sections that take part; the rest is in the way
var closed:=false
var pos:=PackedVector2Array()
var way:=PackedVector2Array()
var msg:=""
var typing:=false
var working:=""
var changed:=false
var map_r:Rect2
var board:Control
var clear_sure:=false
class Board extends Control:
	var ed
	func _draw(): ed.draw_board(self)
func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	board=Board.new()
	board.ed=self
	board.clip_contents=true
	board.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(board)
func _process(dt):
	if visible:
		time+=dt
		queue_redraw()
		board.queue_redraw()
func enter():
	visible=true
	working=""
	if recipes.is_empty(): recipes=FileAccess.open("res://data/sections.bin",FileAccess.READ).get_var()
	if segs.is_empty():
		choosing=true
		idx=clampi(game.selected,0,35)
		take(false)
func leave():
	visible=false
	segs=[]
	game.own_list=null
	game.to_menu()
# ---------- loading and saving ----------
func take(own_one:bool): # the original circuit, or the one saved in its place
	var info=game.own_index().get(idx)
	if own_one and info!=null and info.has("segs"):
		segs=info.segs.duplicate(true)
		things=info.things.duplicate(true)
		ship=info.ship
		words=info.words
	else:
		segs=recipes[idx].segs.duplicate(true)
		things=[]
		ship=false
		words=""
	at=0
	changed=false
	clear_sure=false
	refresh()
	fit()
func course()->Array: return segs.slice(0,used)+closing
func definition()->Dictionary:
	var R=recipes[idx]
	return {"name":R.name,"country":R.country,"note":"Made in the track editor.","num":idx%3+1,"index":idx,"env":R.env,"segs":course(),"things":things.filter(func(t): return t[1]<used),"airship":(words if words.strip_edges()!="" else String(R.name)) if ship else ""}
func build(path:String):
	working="Building the land around the road…"
	for q in 3: await get_tree().process_frame
	var d=Maker.pack(Maker.make(definition()))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	for k in 2:
		var f=FileAccess.open_compressed(path,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
		if f==null:
			working=""
			msg="The file could not be written."
			return null
		f.store_var(d)
		f.close()
		if k==0: # the line the opponents drive, worked out once
			var T=Track.new(idx,path)
			d.line_x=T.line_x
			d.line_sl=T.line_sl
			d.line_v=T.line_v
	working=""
	return d
func save():
	if not ready_to_drive(): return
	var d=await build(game.own_file(idx))
	if d==null: return
	var pts=PackedVector2Array()
	for q in range(0,d.N,6): pts.append(Vector2(d.PX[q],d.PZ[q]))
	var e=d.env
	var f=FileAccess.open(game.tracks_dir()+"/i%02d.bin"%idx,FileAccess.WRITE)
	f.store_var({"name":d.name,"country":d.country,"note":d.note,"km":d.L/1000.0,"weather":e.weather,"temp":int(e.temp),"night":e.get("night",false),"snow":e.get("snow",false),"wet":float(e.get("wet",0)),"line":pts,
		"segs":course(),"things":things,"ship":ship,"words":words})
	f.close()
	game.set_own(true)
	segs=course()
	refresh()
	changed=false
	msg="Saved. Own tracks are now on: quick races and new seasons use it (see Options)."+("" if d.lost==0 else " %d objects had no room."%d.lost)
func drive():
	if working!="" or not ready_to_drive(): return
	var p=game.tracks_dir()+"/practice.bin"
	if await build(p)!=null: game.practice(p,idx)
func ready_to_drive()->bool:
	if not closed: msg="The road cannot get back to the start from here. Delete or bend some sections."
	return closed
# ---------- the shape of the road ----------
func refresh():
	var w=Maker.walk(segs)
	pos=PackedVector2Array()
	for p in w: pos.append(Vector2(p[0],p[2]))
	closing=[]
	closed=false
	var n=segs.size()
	var most=n # the road may not cross itself
	for i in range(1,n+1):
		for j in range(0,i-5):
			if n-i+j<=5 and pos[n].distance_to(pos[0])<60.0: continue # the last sections of a finished lap come home here
			if pos[i].distance_squared_to(pos[j])<APART*APART: most=i-1; break
		if most<n: break
	used=most
	if most==n and n>=40 and pos[n].distance_to(pos[0])<32.0 and absf(absf(w[n][3])-TAU)<.25: closed=true
	else:
		for k in most-FIXED+1:
			var m=most-k
			var c=home(w[m],m)
			if c.size()>0:
				closing=c
				used=m
				closed=true
				break
		if not closed: used=most
	way=PackedVector2Array()
	if closed and closing.size()>0:
		w=Maker.walk(segs.slice(0,used)+closing)
		for i in range(used,w.size()): way.append(Vector2(w[i][0],w[i][2]))
	at=clampi(at,0,segs.size()-1)
func home(e:Array,m:int)->Array: # bend, straight, bend, and the straight before the line; the shortest way that keeps clear of the road
	var P=Vector2(e[0],e[2])
	var h:float=e[3]
	var Q=Vector2(0,BACK*Maker.SEG)
	var unit=TAU/64.0
	var best=[]
	var short=1e9
	for t in [2.0,3.0,4.0,5.0]:
		var R=Maker.SEG/(t*unit)
		for a in [1.0,-1.0]:
			for b in [1.0,-1.0]:
				var D=(Q+Vector2(b*R,0))-(P+Vector2(cos(h),sin(h))*a*R)
				var s=D.length()
				var th=atan2(D.x,-D.y)
				if a!=b:
					if s<2.0*R: continue
					th+=a*asin(2.0*R/s)
					s=sqrt(s*s-4.0*R*R)
				var A1=fposmod(a*(th-h),TAU)
				var A2=fposmod(-b*th,TAU)
				if A1>TAU-.05: A1=0.0
				if A2>TAU-.05: A2=0.0
				var len=(A1+A2)*R+s
				if len>=short or len>2600.0: continue
				var c=[]
				for q in [[A1,a],[-1.0,0.0],[A2,b]]:
					var n=roundi(s/Maker.SEG) if q[0]<0.0 else ceili(q[0]/(t*unit)-.05)
					for i in n: c.append([0.0 if q[0]<0.0 else q[1]*q[0]/unit/n,0.0])
				for i in BACK: c.append([0.0,0.0])
				if m+c.size()<40: continue
				if not clear_of(e,m,c): continue
				short=len
				best=c
	var g=clampf(-e[1]/Maker.RISE/maxi(1,best.size()),-6.0,6.0) # back to the height of the start
	for c in best: c[1]=g
	return best
func clear_of(e:Array,m:int,c:Array)->bool:
	var x=PackedVector2Array()
	var p=Vector2(e[0],e[2])
	var h:float=e[3]
	for s in c:
		h+=s[0]*TAU/128.0
		p+=Vector2(sin(h),-cos(h))*Maker.SEG
		h+=s[0]*TAU/128.0
		x.append(p)
	if p.length()>26.0: return false
	var n=m+c.size()
	var q=APART*APART
	for i in x.size():
		var k=m+1+i
		for j in m+1:
			if k-j<=5 or n-k+j<=5: continue
			if x[i].distance_squared_to(pos[j])<q: return false
		for j in i-5:
			if n-(i-j)<=5: continue
			if x[i].distance_squared_to(x[j])<q: return false
	return true
func fits()->bool: # the land is 3.2 km wide
	var r=Rect2(pos[0],Vector2.ZERO)
	for p in pos: r=r.expand(p)
	return maxf(r.size.x,r.size.y)<2300.0
# ---------- what the buttons and keys do ----------
func step(d:int): at=clampi(at+d,0,segs.size()-1); msg=""; look()
func look(): # keeps the chosen section in sight
	var p=spot(pos[at])
	if not Rect2(Vector2.ZERO,map_r.size).grow(-60).has_point(p): mid=pos[at]
func edited(): changed=true; clear_sure=false; msg=""; refresh()
func bend(d:int):
	if at<FIXED: msg="The start and the pits cannot be changed."; return
	var old=segs[at][0]
	segs[at][0]=clampi(roundi(old)+d,-6,6)
	edited()
	if not fits():
		segs[at][0]=old
		refresh()
		msg="The circuit would become too large."
func hill(d:int):
	if at<FIXED: msg="The start and the pits cannot be changed."; return
	segs[at][1]=clampi(roundi(segs[at][1])+d,-8,8)
	edited()
func add():
	if segs.size()>=230: msg="The circuit is long enough."; return
	if closed and closing.is_empty(): msg="The circuit is complete. Delete sections at the end to change the way back."; return
	if used<segs.size(): msg="The last sections are in the way of the road. Delete or bend them first."; return
	segs.append([0,0])
	refresh()
	var bad=pos.size()<=segs.size() or not fits()
	for j in segs.size()-5: if pos[segs.size()].distance_to(pos[j])<APART: bad=true
	if bad:
		segs.pop_back()
		refresh()
		msg="A new section would lie over another piece of road."
		return
	edited()
	at=segs.size()-1
	look()
func remove():
	if segs.size()<=FIXED: msg="The start and the pits cannot be changed."; return
	segs.pop_back()
	things=things.filter(func(t): return t[1]<segs.size())
	at=mini(at,segs.size()-1)
	edited()
	at=segs.size()-1
func wipe():
	if not clear_sure: clear_sure=true; msg="Press again to clear the whole circuit."; return
	segs=[]
	for i in FIXED: segs.append([0,0])
	things=[]
	at=0
	edited()
	fit()
func put(side:float):
	if at<FREE: msg="No objects next to the start and the pits."; return
	if things.any(func(t): return t[1]==at and t[2]==side): msg="There already is an object on this side."; return
	if things.size()>=80: msg="No more than 80 objects."; return
	things.append([THINGS[obj][0],at,side])
	changed=true
	msg=""
func take_away():
	var n=things.size()
	things=things.filter(func(t): return t[1]!=at)
	msg="" if n!=things.size() else "There is no object here."
	changed=true
func scroll(d:int): obj=posmod(obj+d,THINGS.size())
func scale_map(f:float): zoom=clampf(zoom*f,.12,2.5)
func fit():
	var r=Rect2(pos[0],Vector2.ZERO)
	for p in pos: r=r.expand(p)
	for p in way: r=r.expand(p)
	r=r.grow(90)
	var s=map_r.size if map_r.size.x>10 else Vector2(1300,850)
	mid=r.get_center()
	zoom=clampf(minf(s.x/r.size.x,s.y/r.size.y),.12,1.6)
func to_choice(): choosing=true; msg=""; typing=false
func pick_track(i:int):
	idx=i
	segs=[]
	take(true)
func airship(): ship=not ship; typing=ship; changed=true
# ---------- input ----------
func _gui_input(e):
	if working!="": accept_event(); return
	if not choosing and e is InputEventMouse and map_r.has_point(e.position):
		if e is InputEventMouseMotion and e.button_mask&1: mid-=e.relative/zoom
		if e is InputEventMouseButton and e.pressed:
			if e.button_index in [4,5]: scale_map(1.15 if e.button_index==4 else 1/1.15)
			elif e.button_index==1: # a click on the road chooses that section
				var p=(e.position-map_r.position-map_r.size*.5)/zoom+mid
				var near=30.0/zoom
				for i in segs.size():
					var d=pos[i].lerp(pos[i+1],.5).distance_to(p)
					if d<near:
						near=d
						at=i
						typing=false
		accept_event()
		return
	super(e)
func _input(e):
	if not visible or not (e is InputEventKey) or not e.pressed: return
	if e.keycode==KEY_ESCAPE and e.shift_pressed: return
	get_viewport().set_input_as_handled()
	if working!="": return
	if typing:
		match e.keycode:
			KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE: typing=false
			KEY_BACKSPACE: words=words.left(-1); changed=true
			_:
				if e.unicode>=32 and words.length()<60:
					words+=char(e.unicode)
					changed=true
		return
	if choosing:
		if e.echo: return
		match e.keycode:
			KEY_ESCAPE: leave()
			KEY_RIGHT: pick_track((idx+3)%36)
			KEY_LEFT: pick_track((idx+33)%36)
			KEY_UP: pick_track(idx-idx%3+(idx+2)%3)
			KEY_DOWN: pick_track(idx-idx%3+(idx+1)%3)
			KEY_ENTER,KEY_KP_ENTER: open()
		return
	match e.keycode:
		KEY_UP: at=segs.size()-1 if e.shift_pressed else mini(at+1,segs.size()-1); msg=""; look()
		KEY_DOWN: at=0 if e.shift_pressed else maxi(at-1,0); msg=""; look()
		KEY_LEFT: bend(-1)
		KEY_RIGHT: bend(1)
		KEY_PLUS,KEY_EQUAL,KEY_KP_ADD: hill(1)
		KEY_MINUS,KEY_KP_SUBTRACT: hill(-1)
		KEY_DELETE: remove()
		KEY_INSERT,KEY_HELP,KEY_ENTER,KEY_KP_ENTER: add()
		KEY_F1: if not e.echo: drive()
		KEY_ESCAPE: if not e.echo: to_choice()
func open(): choosing=false; msg=""; fit()
# ---------- drawing ----------
func spot(p:Vector2)->Vector2: return (p-mid)*zoom+map_r.size*.5
func _draw():
	u=clampf(size.y/1000.0,.55,1.6)
	hits=[]
	draw_rect(Rect2(Vector2.ZERO,size),Color("#0b1016"))
	board.visible=not choosing
	if choosing: draw_choice()
	else: draw_desk()
	if working!="":
		draw_rect(Rect2(Vector2.ZERO,size),Color(8/255.,10/255.,14/255.,.8))
		board.visible=false
		hits=[]
		spaced(f7,size*.5,working.to_upper(),22,3,TEXT,1)
func draw_choice():
	var y=head(maxf(20,size.y*.5-370),"Track editor","Choose a country and a track, then press OK")
	var W=minf(1080,size.x-60)
	var x=size.x*.5-W*.5
	var bw=(W-50)/6
	for c in 12: key_button(Rect2(x+(c%6)*(bw+10),y+(c/6)*58,bw,48),Career.COUNTRIES[c].to_upper(),idx/3==c,func(): pick_track(c*3+idx%3))
	y+=132
	for t in 3: key_button(Rect2(size.x*.5-245+t*165,y,155,48),"TRACK %d"%(t+1),idx%3==t,func(): pick_track(idx-idx%3+t))
	y+=66
	var r=Rect2(x,y,W,300)
	Screens.box(self,r)
	var L=pos.duplicate()
	L.append_array(way)
	outline(Rect2(r.position+Vector2(30,24),Vector2(W*.45,252)),L,4)
	var tx=x+W*.55
	txt(f7,Vector2(tx,y+50),recipes[idx].name,28,TEXT)
	txt(b4,Vector2(tx,y+86),recipes[idx].country,17,GOLD)
	wrap_text(b4,Vector2(tx,y+106),recipes[idx].note,16,MUTED,W*.42,22)
	weather_icon(Vector2(tx+10,y+186),game.index[idx],1.2)
	txt(f5,Vector2(tx+34,y+186),weather_text(game.index[idx]),14,TEXT)
	if game.own_index().has(idx): txt(f6,Vector2(tx,y+230),"Your own version is loaded",16,GREEN)
	buttons_center(y+326,[["OK",true,open],["Main menu",false,leave]])
func draw_desk():
	var side=430.0
	map_r=Rect2(24,24,size.x-side-68,size.y-48)
	rr(map_r.grow(3),Color("#131b22"),6,LINE,1)
	board.position=map_r.position
	board.size=map_r.size
	var x=size.x-side-20
	var y=30.0
	var full=course().size() if closed else segs.size()
	txt(f7,Vector2(x,y+12),recipes[idx].name,24,TEXT)
	txt(b4,Vector2(x,y+38),"%s, track %d%s"%[recipes[idx].country,idx%3+1," · not saved" if changed else ""],15,GOLD if changed else MUTED)
	y+=60
	Screens.box(self,Rect2(x,y,side,76))
	var s=segs[at]
	var facts=[["LENGTH","%.2f km"%(full*.02)],["SECTION","%d / %d"%[at+1,segs.size()]],["ANGLE","%s%.0f°"%["" if s[0]==0 else ("L " if s[0]<0 else "R "),absf(s[0])*5.625]],["GRADIENT","%+.0f %%"%(s[1]*Maker.RISE*5.0)]]
	for q in 4:
		var v=facts[q]
		spaced(f5,Vector2(x+16+q*105,y+22),v[0],10,1.5,MUTED)
		txt(f7,Vector2(x+16+q*105,y+50),v[1],18,TEXT)
	y+=92
	var row=func(yy:float,l:Array):
		var w=(side-10*(l.size()-1))/l.size()
		for i in l.size(): key_button(Rect2(x+i*(w+10),yy,w,42),l[i][0],l[i][2] if l[i].size()>2 else false,l[i][1])
	row.call(y,[["ADD SECTION",add],["DELETE LAST",remove]])
	row.call(y+50,[["BACK",func(): step(-1)],["FORWARD",func(): step(1)]])
	row.call(y+100,[["BEND LEFT",func(): bend(-1)],["BEND RIGHT",func(): bend(1)]])
	row.call(y+150,[["HILL UP",func(): hill(1)],["HILL DOWN",func(): hill(-1)]])
	row.call(y+200,[["ZOOM IN",func(): scale_map(1.25)],["ZOOM OUT",func(): scale_map(.8)],["ALL",fit]])
	y+=256
	Screens.box(self,Rect2(x,y,side,152))
	key_button(Rect2(x+12,y+12,44,40),"<",false,func(): scroll(-1))
	key_button(Rect2(x+side-56,y+12,44,40),">",false,func(): scroll(1))
	txt(f7,Vector2(x+side*.5,y+32),THINGS[obj][1],17,TEXT,1)
	key_button(Rect2(x+12,y+62,(side-34)*.5,38),"ADD LEFT",false,func(): put(-1.0))
	key_button(Rect2(x+22+(side-34)*.5,y+62,(side-34)*.5,38),"ADD RIGHT",false,func(): put(1.0))
	key_button(Rect2(x+12,y+108,side-24,34),"REMOVE OBJECTS HERE",false,take_away)
	y+=164
	key_button(Rect2(x,y,side*.36,42),"AIRSHIP",ship,airship)
	var tr=Rect2(x+side*.36+10,y,side*.64-10,42)
	if ship: hit(tr,func(): typing=true,8)
	rr(tr,Color("#10141b"),8,CYAN if typing else LINE,1)
	var show=words+("_" if typing and fmod(time,1.0)<.55 else "")
	while f5.get_string_size(show,0,-1,15).x>tr.size.x-24: show=show.substr(1)
	txt(f5,Vector2(tr.position.x+12,tr.get_center().y),show if show!="" else ("Click to type a message" if ship else "Off"),15,TEXT if show!="" else MUTED)
	y+=54
	row.call(y,[["LOAD",func(): take(true); msg="Loaded." if game.own_index().has(idx) else "Nothing saved yet: this is the original."],["ORIGINAL",func(): take(false)],["CLEAR",wipe,clear_sure]])
	row.call(y+50,[["PRACTICE  F1",drive],["SAVE",save,changed]])
	row.call(y+100,[["COUNTRIES",to_choice],["MAIN MENU",leave]])
	y+=152
	if msg!="": wrap_text(b5,Vector2(x,y),msg,15,GOLD,side,20)
	elif not closed: wrap_text(b5,Vector2(x,y),"The road cannot get back to the start from here.",15,RED,side,20)
	elif used<segs.size(): wrap_text(b5,Vector2(x,y),"The red sections are left out: the way back lies there now.",15,RED,side,20)
	else: wrap_text(b4,Vector2(x,y),"Arrows: move and bend · + and - hills · Insert adds · Delete removes the last section",14,MUTED,side,19)
func draw_board(q:Control):
	if pos.size()<2 or choosing: return
	var g=100.0*zoom
	if g>14.0:
		var o=spot(Vector2.ZERO)
		var x=fposmod(o.x,g)
		while x<q.size.x:
			q.draw_line(Vector2(x,0),Vector2(x,q.size.y),Color(1,1,1,.05),1)
			x+=g
		var y=fposmod(o.y,g)
		while y<q.size.y:
			q.draw_line(Vector2(0,y),Vector2(q.size.x,y),Color(1,1,1,.05),1)
			y+=g
	var w=maxf(5.0,15.0*zoom)
	var whole=PackedVector2Array()
	for i in used+1: whole.append(spot(pos[i]))
	q.draw_polyline(whole,Color("#0a0c10"),w+6,true)
	for i in way.size()-1:
		var a=spot(way[i])
		var b=spot(way[i+1])
		q.draw_line(a,a.lerp(b,.6),Color("#8d97a5"),w*.7,true)
	for i in segs.size(): # hills lighter, valleys darker, by height
		var a=spot(pos[i])
		var b=spot(pos[i+1])
		var col=Color("#ff5a4d",.75) if i>=used else Color("#5d8fd8") if i<FIXED else Color("#aab2bd")
		if i>=FIXED and i<used and segs[i][1]!=0: col=Color("#e8b04a").lerp(Color("#f6e3b4"),clampf(segs[i][1]/8.0,0,1)) if segs[i][1]>0 else Color("#4fae9a").lerp(Color("#2b6d62"),clampf(-segs[i][1]/8.0,0,1))
		q.draw_line(a,b,col,w,true)
		q.draw_circle(a,w*.5,col,true,-1,true)
		if zoom>.5:
			var n=(b-a).normalized().orthogonal()
			q.draw_line(a-n*w*.5,a+n*w*.5,Color(0,0,0,.35),1,true)
	for t in things:
		if t[1]>=segs.size(): continue
		var a=pos[t[1]]
		var b=pos[t[1]+1]
		var d=(b-a).normalized()
		var p=spot((a+b)*.5+Vector2(-d.y,d.x)*t[2]*maxf(26.0,18.0/zoom))
		q.draw_circle(p,9,Color("#0a0c10"),true,-1,true)
		q.draw_circle(p,7,{"board":CYAN,"house":Color("#e58a5a"),"trees":GREEN,"bush":Color("#9ccc5a")}.get(t[0],Color("#b9a58c")),true,-1,true)
		q.draw_string(f7,p+Vector2(-4,5),String(t[0]).left(1).to_upper(),0,-1,12,Color("#0a0c10"))
	var A=spot(pos[at])
	var B=spot(pos[at+1])
	var beat=.55+.45*sin(time*7)
	q.draw_line(A,B,Color(GOLD,beat),w+4,true)
	var dir=(B-A).normalized()
	var tip=(A+B)*.5+dir*(w*.5+7)
	q.draw_colored_polygon(PackedVector2Array([tip,tip-dir*13+dir.orthogonal()*8,tip-dir*13-dir.orthogonal()*8]),TEXT)
	var S=spot(pos[0]) # the line
	var n=(spot(pos[1])-S).normalized().orthogonal()
	q.draw_line(S-n*(w*.5+9),S+n*(w*.5+9),Color.WHITE,4,true)
	q.draw_string(f6,S+Vector2(w*.5+16,5),"START",0,-1,13,TEXT)
