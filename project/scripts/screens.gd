class_name Screens
# The larger menu screens, drawn on the UI that is handed in (U)
static func box(U,r:Rect2,a:=.85): U.rr(r,Color(13/255.,16/255.,23/255.,a),14,U.LINE,1)
static func dress(U,r:Rect2,i:int,line:PackedVector2Array): # a small photo with the course over it
	U.picture(r,i)
	U.outline(Rect2(r.end-Vector2(r.size.y*.62,r.size.y*.58),Vector2(r.size.y*.52,r.size.y*.48)),line,2.0)
# the course from above, slowly turning, three times: whole, start, far side
static func plan(U,r:Rect2,I:Dictionary,t:float):
	var a=Vector2(1e9,1e9)
	var b=-a
	for p in I.line:
		a=a.min(p)
		b=b.max(p)
	var mid=(a+b)*.5
	for v in 3:
		var w=Rect2(r.position+Vector2(v*(r.size.x+20)/3.0,0),Vector2((r.size.x-40)/3.0,r.size.y))
		U.rr(w,Color(8/255.,10/255.,14/255.,.66),12,U.LINE,1)
		var k=minf(w.size.x-50,w.size.y-50)/(b-a).length()
		var c=mid
		if v>0:
			k*=2.4
			c=I.line[0 if v==1 else I.line.size()/2]
		var q=PackedVector2Array()
		var last=null
		for i in I.line.size()+1:
			var p=((I.line[i%I.line.size()]-c)*k).rotated(t*.25+v*1.3)
			q.append(p)
		var inner=Rect2(-w.size*.5+Vector2(14,14),w.size-Vector2(28,28))
		for i in q.size()-1:
			var hit=clip(q[i],q[i+1],inner)
			if hit.is_empty(): continue
			U.draw_line(hit[0]+w.get_center(),hit[1]+w.get_center(),Color(0,0,0,.6),8,true)
		for i in q.size()-1:
			var hit=clip(q[i],q[i+1],inner)
			if not hit.is_empty(): U.draw_line(hit[0]+w.get_center(),hit[1]+w.get_center(),U.TEXT,3.4,true)
		if inner.has_point(q[0]): U.draw_rect(Rect2(q[0]+w.get_center()-Vector2(5,5),Vector2(10,10)),U.GOLD)
		U.spaced(U.f5,w.position+Vector2(16,18),["THE COURSE","START AND PITS","FAR SIDE"][v],10,2,U.MUTED)
static func clip(a:Vector2,b:Vector2,r:Rect2)->Array: # the part of a line inside a rectangle
	var t0=0.0
	var t1=1.0
	var d=b-a
	for e in [[-d.x,a.x-r.position.x],[d.x,r.end.x-a.x],[-d.y,a.y-r.position.y],[d.y,r.end.y-a.y]]:
		if absf(e[0])<1e-9:
			if e[1]<0: return []
			continue
		var t=e[1]/e[0]
		if e[0]<0: t0=maxf(t0,t)
		else: t1=minf(t1,t)
	return [a+d*t0,a+d*t1] if t0<t1 else []
# ---------- options ----------
static func choice(U,x:float,y:float,w:float,label:String,value:String,f:Callable,on:=true):
	var r=Rect2(x,y,w,44)
	var hov=U.hit(r,f if on else func(): pass,8)
	U.rr(r,Color(1,1,1,.10 if hov and on else .045),8,U.LINE,1)
	U.txt(U.b5,Vector2(x+16,y+22),label,15,U.MUTED if on else Color(U.MUTED,.4))
	U.txt(U.f7,Vector2(x+w-16,y+22),value,16,U.TEXT if on else Color(U.TEXT,.3),2)
static func options(U):
	U.shade()
	var g=U.game
	U.back=func(): g.to_menu()
	var y=U.head(maxf(20,(U.size.y-690)/2),"Options","Click a line to change it")
	var W=minf(1080.0,U.size.x-60)
	var cw=(W-24)/2
	for s in 2:
		var D=g.drivers[s]
		var on=s==0 or g.drivers_n==2
		var x=U.size.x/2-W/2+s*(cw+24)
		box(U,Rect2(x,y,cw,330))
		U.spaced(U.f7,Vector2(x+20,y+26),"PLAYER %s"%["ONE","TWO"][s],16,2,U.GOLD if on else Color(U.MUTED,.5))
		var typing=U.naming==100+s
		var nm=U.typed+("_" if fmod(U.time,1.0)<.55 else " ") if typing else D.name
		choice(U,x+14,y+48,cw-28,"Player name",nm,func():
			U.naming=100+s
			U.typed="" if D.name.begins_with("Player") else D.name,on)
		choice(U,x+14,y+96,cw-28,"Control method",D.METHODS[D.method],func():
			D.method=(D.method+1)%4
			g.options_changed(),on)
		choice(U,x+14,y+144,cw-28,"Gearbox",D.GEARBOX[D.gearbox],func():
			D.gearbox=1-D.gearbox
			g.options_changed(),on)
		choice(U,x+14,y+192,cw-28,"Throttle (joystick only)",D.THROTTLE[D.throttle],func():
			D.throttle=1-D.throttle
			g.options_changed(),on and D.method>1)
		choice(U,x+14,y+240,cw-28,"Steering sensitivity",D.SENS[D.sens],func():
			D.sens=(D.sens+1)%3
			g.options_changed(),on)
		var help=""
		match D.method:
			0: help=("Arrows, Enter turbo, . and , change gear" if s==0 else "W A S D, Space turbo, E and Q change gear") if g.drivers_n==2 else "Arrows or W A S D, Shift turbo, E and Q change gear"
			1: help="Left button accelerates, right button brakes, wheel button turbo"
			_: help="Joystick %d %s"%[D.method-1,"is connected" if (D.method-2) in Input.get_connected_joypads() else "is not connected"]
		U.txt(U.b4,Vector2(x+20,y+304),help,14,U.MUTED if on else Color(U.MUTED,.4))
	y+=346
	box(U,Rect2(U.size.x/2-W/2,y,W,158))
	var x=U.size.x/2-W/2+14
	choice(U,x,y+14,W-28,"Number of players",["One","Two, screen in halves"][g.drivers_n-1],func():
		g.drivers_n=3-g.drivers_n
		g.options_changed())
	choice(U,x,y+62,W-28,"Load all own tracks (%d made in the editor)"%g.own_index().size(),"On" if g.own else "Off",func(): g.set_own(not g.own),g.own_index().size()>0)
	choice(U,x,y+110,W-28,"Picture",["Smooth: lighter picture, steadier speed","Balanced","Sharp: finer picture, may be less smooth"][g.picture],func(): g.set_picture((g.picture+1)%3))
	U.buttons_center(y+182,[["Back",true,g.to_menu],["Edit tracks",false,g.open_editor]])
# ---------- quick race: country, then circuit ----------
static func select(U):
	U.shade()
	var g=U.game
	if g.picked<0:
		U.back=g.to_menu
		var n=6
		var cw=minf(300.0,(U.size.x-90-(n-1)*16)/n)
		var hh=(cw-16)*.60+74
		var y=U.head(maxf(24,(U.size.y-(80+2*hh+16+90))/2),"Choose a country","Quick race · twelve countries, three circuits each")
		for c in 12:
			var r=Rect2(U.size.x/2-(n*cw+(n-1)*16)/2+(c%n)*(cw+16),y+(c/n)*(hh+16),cw,hh)
			var p=U.card(r,func(): g.pick(c),c*3+1,false)
			U.outline(Rect2(p.end-Vector2(70,60),Vector2(60,50)),g.info(c*3).line,2.0)
			U.txt(U.f7,Vector2(p.position.x+4,p.end.y+20),Career.COUNTRIES[c],17,U.TEXT)
			U.txt(U.b5,Vector2(p.position.x+4,p.end.y+45),"3 circuits",14,U.MUTED)
			for q in 3: U.weather_icon(Vector2(p.end.x-12-(2-q)*24,p.end.y+45),g.info(c*3+q),.95)
		U.buttons_center(y+2*hh+16+26,[["Main menu",false,g.to_menu]])
		return
	var c:int=g.picked
	U.back=func(): g.open_select(true)
	if g.selected_next<0 or g.selected_next/3!=c: g.selected_next=g.selected if g.selected/3==c else c*3
	var cw=minf(420.0,(U.size.x-120-2*18)/3)
	var hh=(cw-16)*.52+112
	var y=U.head(maxf(24,(U.size.y-(80+hh+110))/2),Career.COUNTRIES[c],"Quick race · 3 laps · 20 cars")
	for q in 3:
		var i=c*3+q
		var I=g.info(i)
		var r=Rect2(U.size.x/2-(3*cw+36)/2+q*(cw+18),y,cw,hh)
		var p=U.card(r,func(): g.selected_next=i,i,i==g.selected_next)
		U.outline(Rect2(p.end-Vector2(118,98),Vector2(104,84)),I.line,2.6)
		var ty=p.end.y+18
		U.txt(U.f7,Vector2(p.position.x+4,ty),"Track %d · %s"%[q+1,I.name],18,U.TEXT)
		U.wrap_text(U.b4,Vector2(p.position.x+4,ty+12),I.note,14,U.MUTED,cw-30,18)
		U.weather_icon(Vector2(p.position.x+12,r.end.y-18),I,1.0)
		U.txt(U.f5,Vector2(p.position.x+28,r.end.y-18),U.weather_text(I),12,U.TEXT)
		var best=g.laps.get(i)
		U.txt(U.f5,Vector2(p.end.x-4,r.end.y-18),("Best "+g.fmt(best)+"  ·  " if best else "")+"%.1f km"%I.km,12,U.GOLD if best else U.MUTED,2)
	U.buttons_center(y+hh+32,[["Race",true,g.open_disc],["Back",false,U.back]])
# ---------- the season: continue or start again ----------
static func season(U):
	U.shade()
	var g=U.game
	var C=g.career
	if C==null: return
	U.back=g.to_menu
	var y=U.head(U.size.y/2-190,"S.C.R. Challenge","Twelve countries, three races each")
	box(U,Rect2(U.size.x/2-330,y,660,138))
	var L=[["Now in",Career.COUNTRIES[C.at]+("" if C.next>=3 else ", race %d of 3"%(C.next+1))],["Countries completed","%d of 12"%C.done.size()],["Championship","%d points, P%d"%[C.pts.get(0,0),C.drivers().find(0)+1]],["Bank",U.dollars(C.money)]]
	for i in 4:
		U.txt(U.b4,Vector2(U.size.x/2-300,y+26+i*29),L[i][0],16,U.MUTED)
		U.txt(U.f7,Vector2(U.size.x/2+300,y+26+i*29),L[i][1],17,U.GOLD if i==3 else U.TEXT,2)
	U.buttons_center(y+166,[["Continue",true,g.carry_on],["Load game",false,func(): g.open_files(false,"season")],["New season" if U.sure!=1 else "Really start over?",false,func():
		if U.sure==1: g.new_season()
		else: U.sure=1],["Main menu",false,g.to_menu]])
# ---------- race selection on the world map ----------
static func map(U):
	U.draw_rect(Rect2(Vector2.ZERO,U.size),Color("#0b1118"))
	var g=U.game
	var C=g.career
	if C==null: return
	U.back=g.to_menu
	var side=400.0
	var M=Rect2(30,30,U.size.x-side-80,U.size.y-60)
	U.rr(M.grow(3),Color("#16232e"),6,U.LINE,1)
	if U.chart==null:
		U.chart=WorldMap.new()
		U.chart.ui=U
		U.add_child(U.chart)
		U.chart.center(C.at)
	U.chart.show_at(M)
	for c in 12: # the marks can be clicked too
		var p=M.position+U.chart.spot(c)
		if C.open(c) and M.grow(-14).has_point(p): U.hit(Rect2(p-Vector2(16,16),Vector2(32,32)),func(): g.picked=c,16)
	var marks=U.hits.size()
	var x=U.size.x-side-20
	# 1: small world map with the costs and the bank
	var r=Rect2(x,30,side-10,250)
	box(U,r)
	var k=(r.size.x-30)/360.0
	var o=r.position+Vector2(r.size.x/2,112)
	for p in WorldMap.Land.pieces if WorldMap.Land.pieces!=null else []:
		var q=PackedVector2Array()
		for i in range(0,p[0].size(),3): q.append(o+p[0][i]*k*Vector2(1,.95))
		if q.size()>2:
			q.append(q[0])
			U.draw_polyline(q,Color("#5e7466"),1.0,true)
	for c in 12: U.draw_circle(o+Vector2(Career.PLACE[c][1],-Career.PLACE[c][0]*.95)*k,3.2 if c!=g.picked else 5.0,U.MUTED if not C.open(c) else (U.GOLD if c==g.picked else U.CYAN),true,-1,true)
	U.txt(U.b4,Vector2(x+18,196),"Travel to "+Career.COUNTRIES[g.picked] if g.picked>=0 else "Travel costs",15,U.MUTED)
	U.txt(U.f7,Vector2(r.end.x-18,196),U.dollars(C.cost(g.picked)) if g.picked>=0 else "—",18,U.RED if g.picked>=0 and C.cost(g.picked)>C.money else U.TEXT,2)
	U.txt(U.b4,Vector2(x+18,228),"Bank",15,U.MUTED)
	U.txt(U.f7,Vector2(r.end.x-18,228),U.dollars(C.money),18,U.GOLD,2)
	U.txt(U.b4,Vector2(x+18,258),"%d of 12 countries completed"%C.done.size(),13,U.MUTED)
	# 2: a button for every country
	var y=296.0
	for c in 12:
		var b=Rect2(x+(c%2)*((side-10)/2+3),y+(c/2)*58,(side-10)/2-3,52)
		var ok=C.open(c)
		if ok:
			var hov=U.hit(b,func():
				g.picked=c
				g.note=""
				U.chart.center(c),8)
			U.rr(b,Color(24/255.,29/255.,40/255.,.95) if hov or c==g.picked else Color(13/255.,16/255.,23/255.,.85),8,U.GOLD if c==g.picked else U.LINE,2 if c==g.picked else 1)
			U.txt(U.f7,b.position+Vector2(12,18),Career.COUNTRIES[c],15,U.TEXT)
			U.txt(U.f5,b.position+Vector2(12,37),U.dollars(C.cost(c)),12,U.RED if C.cost(c)>C.money else U.MUTED)
			for q in 3: U.weather_icon(Vector2(b.end.x-14-(2-q)*22,b.position.y+36),g.info(c*3+q),.8)
		else:
			U.rr(b,Color(1,1,1,.03),8)
			U.txt(U.f7,b.position+Vector2(12,18),Career.COUNTRIES[c],15,Color(U.MUTED,.5))
			U.txt(U.f5,b.position+Vector2(12,37),"Completed",12,Color(U.MUTED,.5))
	y+=6*58+14
	if g.picked>=0:
		for q in 3:
			var I=g.info(g.picked*3+q)
			U.weather_icon(Vector2(x+16,y+10+q*24),I,.9)
			U.txt(U.b4,Vector2(x+34,y+10+q*24),I.name,14,U.TEXT)
			U.txt(U.f5,Vector2(x+side-22,y+10+q*24),"%.1f km"%I.km,12,U.MUTED,2)
	else: U.txt(U.b4,Vector2(x+4,y+10),"Choose the next country: a button or a mark.",14,U.MUTED)
	if g.note!="": U.txt(U.b5,Vector2(x+4,y+92),g.note,14,U.RED)
	# 3: exit
	var w=U.bwidth("Exit")
	U.button(U.size.x-30-w,U.size.y-78,"Exit",g.picked>=0,g.travel)
	U.button(x,U.size.y-78,"Main menu",false,g.to_menu)
	if g.picked<0: U.prime=marks
	U.txt(U.b4,Vector2(U.size.x-30-w-14,U.size.y-54),"to the race",13,U.MUTED,2)
# ---------- in-car entertainment ----------
static func disc(U):
	U.shade()
	var g=U.game
	var P=g.player
	U.back=(func():
		g.selected_next=-1
		if g.career: g.to_menu()
		else: g.open_select(true))
	var i:int=g.selected_next if g.selected_next>=0 else g.selected
	var I=g.info(i)
	var W=minf(900.0,U.size.x-60)
	var y=U.head(maxf(20,(U.size.y-560)/2),"In-car entertainment",I.name+", "+I.country+" · pick your music for this race")
	U.purse()
	var r=Rect2(U.size.x/2-W/2,y,W,372)
	U.rr(r.grow(10),Color("#07090d"),22,Color(1,1,1,.06),1)
	U.rr(r,Color("#1b1f27"),14,Color(1,1,1,.14),1)
	U.draw_rect(Rect2(r.position+Vector2(14,8),Vector2(W-28,1)),Color(1,1,1,.12))
	U.spaced(U.f7i,Vector2(r.position.x+26,r.position.y+28),"XJ·AUDIO",15,3,Color("#aeb6c2"))
	U.spaced(U.f5,Vector2(r.end.x-26,r.position.y+28),"COMPACT DISC · DIGITAL TUNER",10,2,Color("#6b7482"),2)
	U.draw_rect(Rect2(r.position.x+W/2-150,r.position.y+24,300,7),Color("#050608"))
	U.draw_rect(Rect2(r.position.x+W/2-150,r.position.y+31,300,1),Color(1,1,1,.18))
	# display
	var d=Rect2(r.position+Vector2(26,52),Vector2(W-52,112))
	U.rr(d,Color("#04130f"),8,Color(0,0,0,1),2)
	var lit=Color("#5dffc3")
	var dim=Color(lit,.16)
	var sound=not P.paused and (P.radio or P.disc>-2)
	var label=("SCAN" if P.scanning else ("TUNER" if P.station<0 else P.STATIONS[P.station][1])) if P.radio else ("SFX" if P.disc==-2 else ("CD AUTO" if P.disc==-1 else "TRACK %d"%(P.disc+1)))
	U.spaced(U.f7,d.position+Vector2(22,34),label,30,3,lit)
	var line="Weak signal: sound effects only once you drive" if P.radio else ("Engine, tyres and wind: sound effects only" if P.disc==-2 else ("The usual tune for this circuit" if P.disc==-1 else "Racing tune %d of 6"%(P.disc+1)))
	if P.paused: line="Paused"
	U.spaced(U.f5,d.position+Vector2(22,72),line.to_upper(),13,1.5,Color(lit,.85))
	for q in [["CD",not P.radio],["RADIO",P.radio],["NR",P.filter],["II",P.paused]].size():
		var e=[["CD",not P.radio],["RADIO",P.radio],["NR",P.filter],["II",P.paused]][q]
		U.spaced(U.f6,d.position+Vector2(22+q*62,96),e[0],11,1.5,lit if e[1] else dim)
	var pos=g.music.get_playback_position() if g.music.playing else 0.0
	U.spaced(U.f7,Vector2(d.end.x-22,d.position.y+34),("%.1f MHz"%P.freq) if P.radio else "%d:%02d"%[int(pos)/60,int(pos)%60],26,2,lit if P.radio or P.disc!=-2 else dim,2)
	for b in 24:
		var h=0.0 if not sound else absf(sin(U.time*(3.1+b*.37)+b*1.7))*absf(sin(U.time*1.9+b*.6))*(1.0-b*.012)*(.5 if P.radio and P.station<0 else 1.0)
		for q in 6: U.draw_rect(Rect2(d.end.x-22-24*9+b*9,d.end.y-12-q*6,7,4),lit if q<h*7 else dim)
	# 2: tracks; the seventh button leaves the choice to the circuit
	var set_disc=func(q):
		P.radio=false
		P.paused=false
		P.disc=q
		P.listen(i)
	var bw=(W-52-6*10)/7
	for q in 7:
		var b=Rect2(r.position.x+26+q*(bw+10),r.position.y+184,bw,46)
		var n=q if q<6 else -1
		U.key_button(b,str(q+1) if q<6 else "AUTO",not P.radio and P.disc==n,func(): set_disc.call(n))
	U.spaced(U.f5,Vector2(r.position.x+26,r.position.y+246),"TRACK SELECT",9,2,Color("#6b7482"))
	var L=[["MODE",false,func():
			P.radio=not P.radio
			P.paused=false
			P.listen(i)
			if P.radio and P.station<0: P.scan()],
		["SFX",not P.radio and P.disc==-2,func(): set_disc.call(-2)],
		["SCAN",P.scanning,func():
			P.radio=true
			P.scan()],
		["PLAY / PAUSE",P.paused,func():
			P.paused=not P.paused
			P.listen(i)],
		["NOISE FILTER",P.filter,func():
			P.filter=not P.filter
			if P.radio and not P.scanning and not P.paused: P.hiss.volume_db=linear_to_db((.05 if P.filter else .16) if P.station>=0 else (.10 if P.filter else .26))],
		["EJECT",false,g.go]]
	var bw2=(W-52-5*10)/6
	for q in 6: U.key_button(Rect2(r.position.x+26+q*(bw2+10),r.position.y+264,bw2,50),L[q][0],L[q][1],L[q][2])
	U.prime=U.hits.size()-1
	U.spaced(U.f5,Vector2(U.size.x/2,r.end.y-22),"EJECT STARTS THE RACE",10,2,Color("#6b7482"),1)
	U.buttons_center(r.end.y+30,[["Start race",true,g.go],["Main menu" if g.career else "Back",false,U.back]])
# ---------- repairs ----------
static func repair(U):
	U.draw_rect(Rect2(Vector2.ZERO,U.size),Color("#0b0e14"))
	var g=U.game
	var C=g.career
	if C==null: return
	if U.workshop==null:
		U.workshop=CarView.new()
		U.workshop.setup(g)
		U.add_child(U.workshop)
	U.workshop.colour(g,C.sel)
	var bill=C.red_bill()
	U.spaced(U.f7,Vector2(50,44),"REPAIRS",30,2,U.TEXT)
	U.txt(U.b4,Vector2(230,47),"Red must be replaced, orange is worn but still works, green is in good condition",15,U.MUTED)
	var side=390.0
	var V=Rect2(40,84,U.size.x-side-100,U.size.y-190)
	U.rr(V.grow(2),Color("#11151c"),12,U.LINE,1)
	var want=Vector2i(V.size*1.3)
	if U.workshop.size!=want: U.workshop.size=want
	U.draw_texture_rect(U.workshop.get_texture(),V,false)
	# parts on the car
	var bs=[]
	for i in 8: bs.append(V.position+U.workshop.spot(i)*V.size)
	for i in 8: # marks that would cover each other move apart
		for j in i: if bs[i].distance_to(bs[j])<52.0: bs[i]+=(bs[i]-bs[j]+Vector2(.1*i,-1)).normalized()*(54.0-bs[i].distance_to(bs[j]))
	for i in 8:
		var s=Career.state(C.health[i])
		var c=bs[i]
		var hov=U.hit(Rect2(c-Vector2(24,24),Vector2(48,48)),func(): U.part=i,24)
		var real=V.position+U.workshop.spot(i)*V.size
		if real.distance_to(c)>4: U.draw_line(real,c,U.LAMP[s],2,true)
		U.draw_circle(c,24,Color(.03,.04,.06,.86),true,-1,true)
		U.draw_arc(c,24,0,TAU,40,Color(U.LAMP[s],1.0 if s<2 else .55+.45*sin(U.time*7)),3.4 if U.part==i or hov else 2.0,true)
		if U.part==i: U.draw_arc(c,30,0,TAU,44,U.TEXT,1.6,true)
		U.part_icon(i,c,14,U.LAMP[s])
	var x=U.size.x-side-30
	# 1: component
	var i=U.part
	var s=Career.state(C.health[i])
	var r=Rect2(x,84,side,196)
	box(U,r)
	U.part_icon(i,r.position+Vector2(50,52),30,U.LAMP[s])
	U.txt(U.f7,r.position+Vector2(98,40),Career.PARTS[i][0],22,U.TEXT)
	U.txt(U.b5,r.position+Vector2(98,68),["Good condition","Worn but serviceable","Must be replaced"][s],15,U.LAMP[s])
	U.draw_rect(Rect2(r.position+Vector2(20,102),Vector2(side-40,7)),Color(1,1,1,.12))
	U.draw_rect(Rect2(r.position+Vector2(20,102),Vector2((side-40)*C.health[i],7)),U.LAMP[s])
	U.txt(U.b4,r.position+Vector2(20,136),"Spare part",15,U.MUTED)
	U.txt(U.f7,r.position+Vector2(20,162),U.dollars(C.price(i)),20,U.TEXT if C.price(i)<=C.money else U.RED)
	if s>0: U.button(r.end.x-20-U.bwidth("Replace"),r.position.y+130,"Replace",true,func(): g.fix(i))
	var fixer=U.hits.size()-1
	# 2: select item
	var y=292.0
	box(U,Rect2(x,y,side,8*36+16))
	for q in 8:
		var st=Career.state(C.health[q])
		var b=Rect2(x+8,y+8+q*36,side-16,34)
		var hov=U.hit(b,func(): U.part=q,6)
		if U.part==q or hov: U.rr(b,Color(1,1,1,.10 if U.part==q else .05),6)
		U.draw_circle(b.position+Vector2(16,17),6,U.LAMP[st],true,-1,true)
		U.txt(U.f6,b.position+Vector2(34,17),Career.PARTS[q][0],15,U.TEXT)
		U.txt(U.f5,Vector2(b.end.x-12,b.position.y+17),U.dollars(C.price(q)) if st else "OK",13,U.MUTED if st==0 else (U.TEXT if C.price(q)<=C.money else U.RED),2)
	y+=8*36+28
	# 3: bank
	box(U,Rect2(x,y,side,78))
	U.txt(U.b4,Vector2(x+20,y+24),"Bank",15,U.MUTED)
	U.txt(U.f7,Vector2(x+side-20,y+24),U.dollars(C.money),20,U.GOLD,2)
	U.txt(U.b4,Vector2(x+20,y+54),"All red parts",15,U.MUTED)
	U.txt(U.f6,Vector2(x+side-20,y+54),U.dollars(bill) if bill else "None",16,U.RED if bill else U.GREEN,2)
	y+=90
	# 4: viewpoint
	for q in 4: U.key_button(Rect2(x+q*(side+8)/4,y,(side+8)/4-8,42),CarView.VIEWS[q].to_upper(),U.workshop.view==q,func(): U.workshop.turn(q))
	if C.two:
		for q in 2: U.key_button(Rect2(x+q*(side+8)/2,y+50,(side+8)/2-8,38),g.drivers[q].name.to_upper(),C.sel==q,func():
			C.sel=q)
	U.wrap_text(U.b5,Vector2(50,U.size.y-94),g.note if g.note!="" else C.advice(),16,U.TEXT if g.note!="" else U.MUTED,U.size.x-side-400,22)
	# 5: exit
	U.back=g.to_menu
	var w=U.bwidth("Exit")
	U.button(U.size.x-30-w,U.size.y-78,"Exit",bill==0,g.leave_repair)
	if bill>C.money: U.button(x-150,U.size.y-78,"Ask the sponsor" if not C.helped else "Give up the team",true,g.ask_sponsor)
	if bill>0 and s>0: U.prime=fixer
# ---------- file requester ----------
static func files(U):
	U.shade()
	var g=U.game
	var saving=U.screen=="save"
	var F=Career.files()
	var W=minf(860.0,U.size.x-60)
	var y=U.head(maxf(20,(U.size.y-620)/2),"Save game" if saving else "Load game","Press a button, type a name of up to 12 characters and press Save" if saving else "Press the button beside a season, then Load")
	box(U,Rect2(U.size.x/2-W/2,y,W,8*46+16))
	for i in 8:
		var r=Rect2(U.size.x/2-W/2+8,y+8+i*46,W-16,42)
		var d=F[i]
		var pick=func():
			if saving:
				U.slot=i
				U.naming=i
				U.typed=str(d.name).left(12) if d!=null else ("" if g.career.name=="Player" else g.career.name.left(12))
			elif d!=null: U.slot=i
		var main=Rect2(r.position,Vector2(r.size.x-(96 if d!=null else 0),42))
		var hov=U.hit(main,pick,8)
		var on=U.slot==i
		if on: U.rr(main,Color(U.GOLD,.14),8,U.GOLD,1)
		elif hov: U.rr(main,Color(1,1,1,.07),8)
		var my=r.position.y+21
		# the button that lights up
		U.rr(Rect2(r.position+Vector2(12,10),Vector2(34,22)),U.GOLD if on else Color("#232832"),5,Color(1,1,1,.2),1)
		U.txt(U.f7,Vector2(r.position.x+29,my),str(i+1),13,Color("#17120a") if on else U.MUTED,1)
		if U.naming==i and saving:
			var w=U.txt(U.f7,Vector2(r.position.x+62,my),U.typed,17,U.TEXT)
			if fmod(U.time,1.0)<.55: U.draw_rect(Rect2(r.position.x+65+w,my-10,2,20),U.GOLD)
			if d!=null: U.txt(U.b4,Vector2(main.end.x-14,my),"Replaces \"%s\""%d.name,13,U.RED,2)
		elif d==null: U.spaced(U.f6,Vector2(r.position.x+62,my),"EMPTY",15,2,Color(U.MUTED,.6))
		else:
			U.txt(U.f7,Vector2(r.position.x+62,my),d.name,17,U.TEXT)
			U.txt(U.b4,Vector2(r.position.x+300,my),"%s · %d races"%[Career.COUNTRIES[d.at],d.races],14,U.MUTED)
			U.txt(U.f6,Vector2(main.end.x-110,my),U.dollars(d.money),14,U.GOLD,2)
			U.txt(U.b4,Vector2(main.end.x-14,my),str(d.get("date","")),13,U.MUTED,2)
		if d!=null and U.naming!=i:
			var er=Rect2(r.end.x-90,r.position.y+5,86,32)
			var hv=U.hit(er,func():
				if U.sure==i:
					U.sure=-1
					g.erase_game(i)
				else: U.sure=i,6)
			U.spaced(U.f5,er.get_center(),"SURE?" if U.sure==i else "DELETE",11,1.5,U.RED if U.sure==i or hv else U.MUTED,1)
	y+=8*46+40
	if g.note!="": U.txt(U.b5,Vector2(U.size.x/2,y-4),g.note,15,U.GREEN if g.note.begins_with("Saved") else U.TEXT,1)
	U.back=g.back_from_files
	var act=(func():
		if U.slot>=0: g.save_game(U.slot,U.typed)
		else: g.note="Press one of the eight buttons first.") if saving else (func():
		if U.slot>=0: g.load_game(U.slot)
		else: g.note="Press one of the buttons first.")
	U.buttons_center(y+18,[["Save" if saving else "Load",U.slot>=0,act],["Exit",U.slot<0,g.back_from_files]])
# ---------- after the race ----------
static func rostrum(U):
	var g=U.game
	U.draw_rect(Rect2(0,0,U.size.x,120),Color(8/255.,10/255.,14/255.,.72))
	U.draw_rect(Rect2(0,U.size.y-170,U.size.x,170),Color(8/255.,10/255.,14/255.,.72))
	U.spaced(U.f7,Vector2(U.size.x/2,46),"THE WINNERS' ROSTRUM",34,3,U.GOLD,1)
	U.txt(U.b4,Vector2(U.size.x/2,88),g.T.d.name+", "+g.T.d.country,17,U.TEXT,1)
	var st=g.standings().filter(func(c): return not c.out)
	for q in mini(3,st.size()):
		var c=st[q]
		var x=U.size.x/2+[0.0,-360.0,360.0][q]
		U.spaced(U.f7,Vector2(x,U.size.y-142),["1ST","2ND","3RD"][q],15,2,[Color("#f4d37a"),Color("#c9cfd8"),Color("#d99a66")][q],1)
		U.txt(U.f7,Vector2(x,U.size.y-114),c.name,22,U.TEXT,1)
		U.txt(U.b4,Vector2(x,U.size.y-88),Career.TEAMS[c.team][1],14,U.MUTED,1)
	U.back=g.to_results
	U.buttons_center(U.size.y-62,[["Continue",true,g.to_results]])
static func medal(i:int,U)->Color: return [Color("#f4d37a"),Color("#c9cfd8"),Color("#d99a66")][i] if i<3 else U.TEXT
static func results(U):
	U.shade()
	var g=U.game
	var st=g.standings()
	var C=g.career
	var me=st.find(g.cars[0])+1
	var I=g.info(g.selected)
	var rh=minf(38.0,(U.size.y-250)/21)
	var y=maxf(14,(U.size.y-(rh*21+190))/2)
	var lost=g.cars[0].out
	U.spaced(U.f7,Vector2(U.size.x/2,y+20),("OUT OF FUEL" if lost else ("VICTORY" if me==1 else ("PODIUM FINISH" if me<=3 else "RACE RESULTS"))),40,2,U.RED if lost else (U.GOLD if me<=3 else U.TEXT),1)
	U.txt(U.b4,Vector2(U.size.x/2,y+56),"%s, %s · your best lap %s"%[I.name,I.country,g.fmt(g.cars[0].best)],16,U.MUTED,1)
	y+=78
	U.purse()
	var w=minf(900,U.size.x*.94)
	var x=U.size.x/2-w/2
	U.rr(Rect2(x,y,w,rh*21),Color(13/255.,16/255.,23/255.,.72),16,U.LINE,1)
	var cols=[["#",18,0],["DRIVER",70,0],["CAR",290,0],["TIME",w-270 if C else w-120,2],["POINTS",w-150,2],["WINNINGS",w-18,2]] if C else [["#",18,0],["DRIVER",70,0],["CAR",290,0],["TIME",w-120,2],["BEST",w-18,2]]
	for c in cols: U.spaced(U.f5,Vector2(x+c[1],y+rh/2),c[0],11,2,U.MUTED,c[2])
	for i in st.size():
		var o=st[i]
		var ry=y+rh*(i+1)
		U.draw_rect(Rect2(x+1,ry,w-2,rh),Color(U.GOLD,.16) if o.player else Color(1,1,1,.03 if i%2 else 0.0))
		var my=ry+rh/2
		U.txt(U.f7,Vector2(x+18,my),str(i+1) if not o.out else "—",15,medal(i,U))
		U.draw_circle(Vector2(x+75,my),5,o.hex,true,-1,true)
		U.txt(U.b4,Vector2(x+90,my),o.name,15,U.TEXT)
		U.txt(U.b4,Vector2(x+290,my),Career.TEAMS[o.team][1],14,U.MUTED)
		var time="No fuel" if o.out else (g.fmt(o.finish_t) if o.done else "+ %.1f s"%maxf(.1,(g.T.L*g.LAPS-o.prog)/50.0+g.race_t-st[0].finish_t))
		if C:
			var got=i<Career.POINTS.size() and not o.out
			U.txt(U.f5,Vector2(x+w-270,my),time,15,U.TEXT,2)
			U.txt(U.f7,Vector2(x+w-150,my),str(Career.POINTS[i]) if got else "0",15,U.TEXT if got else U.MUTED,2)
			U.txt(U.f5,Vector2(x+w-18,my),U.dollars(Career.PRIZE[i]) if got else "—",15,U.GOLD if got else U.MUTED,2)
		else:
			U.txt(U.f5,Vector2(x+w-120,my),time,15,U.TEXT,2)
			U.txt(U.f5,Vector2(x+w-18,my),g.fmt(o.best,1) if is_finite(o.best) else "—",15,U.TEXT,2)
	if C:
		U.back=g.to_table
		U.buttons_center(y+rh*21+22,[["Championship",true,g.to_table]])
	else:
		U.back=g.to_menu
		U.buttons_center(y+rh*21+22,[["Race again",true,g.start_race],["Change circuit",false,func(): g.open_select(true)],["Main menu",false,g.to_menu]])
static func who(g,i:int)->String:
	if i==0: return g.drivers[0].name
	if i==g.SECOND and g.career.two: return g.drivers[1].name
	return g.RIVALS[i-1][0]
static func tables(U,y:float): # the ten best drivers and the makes
	var g=U.game
	var C=g.career
	var W=minf(1120.0,U.size.x-60)
	var cw=(W-24)/2
	var x=U.size.x/2-W/2
	var rh=40.0
	var D=C.drivers()
	box(U,Rect2(x,y,cw,rh*11+58))
	U.spaced(U.f7,Vector2(x+20,y+26),"DRIVERS",16,2,U.GOLD)
	var rows=D.slice(0,10)
	if not (0 in rows): rows.append(0)
	for i in rows.size():
		var n=rows[i]
		var my=y+50+rh*i+rh/2
		if n==0 or (C.two and n==g.SECOND): U.draw_rect(Rect2(x+1,my-rh/2,cw-2,rh),Color(U.GOLD,.16))
		var p=D.find(n)
		U.txt(U.f7,Vector2(x+20,my),str(p+1),16,medal(p,U))
		U.txt(U.b5,Vector2(x+62,my),who(g,n),16,U.TEXT)
		U.txt(U.b4,Vector2(x+230,my),Career.TEAMS[Career.TEAM_OF[n]][1],14,U.MUTED)
		U.txt(U.f7,Vector2(x+cw-20,my),str(C.pts.get(n,0)),16,U.TEXT,2)
	x+=cw+24
	box(U,Rect2(x,y,cw,rh*11+58))
	U.spaced(U.f7,Vector2(x+20,y+26),"CONSTRUCTORS",16,2,U.GOLD)
	var K=C.constructors()
	var top=maxf(1.0,C.team_points(K[0]))
	for i in K.size():
		var t=K[i]
		var my=y+48+57*i+28
		if t==0: U.draw_rect(Rect2(x+1,my-28,cw-2,57),Color(U.GOLD,.16))
		U.txt(U.f7,Vector2(x+20,my-6),str(i+1),18,medal(i,U))
		U.txt(U.f7,Vector2(x+62,my-6),Career.TEAMS[t][1],17,U.TEXT)
		U.txt(U.b4,Vector2(x+300,my-6),"Team "+Career.TEAMS[t][0],14,U.MUTED)
		U.txt(U.f7,Vector2(x+cw-20,my-6),str(C.team_points(t)),18,U.TEXT,2)
		U.draw_rect(Rect2(x+62,my+16,cw-84,4),Color(1,1,1,.08))
		U.draw_rect(Rect2(x+62,my+16,(cw-84)*C.team_points(t)/top,4),Color(Career.TEAMS[t][2]))
static func table(U):
	U.shade()
	var g=U.game
	var C=g.career
	if C==null: return
	var y=U.head(maxf(16,(U.size.y-680)/2),"Championship","After %d of 36 races"%C.races)
	tables(U,y)
	U.back=g.open_repair
	if C.finished(): U.buttons_center(y+516,[["End of the season",true,g.carry_on_final]])
	else: U.buttons_center(y+516,[["Repairs",true,g.open_repair]])
static func final(U):
	U.shade()
	var g=U.game
	var C=g.career
	if C==null: return
	var p=C.drivers().find(0)+1
	var y=U.head(maxf(16,(U.size.y-700)/2),"World champion!" if p==1 else "End of the season","%d races · %d won · P%d in the championship · %s in the bank"%[C.races,C.won,p,U.dollars(C.money)])
	tables(U,y)
	U.back=g.to_menu
	U.buttons_center(y+516,[["New season",true,g.new_season],["Main menu",false,g.to_menu]])
