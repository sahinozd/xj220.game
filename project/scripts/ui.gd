class_name UI extends Control
# HUD and menus redrawn to the same measurements, colours, fonts and texts as the existing game (its HTML/CSS)
const TEXT=Color("#f4f1e8"); const MUTED=Color("#9aa3b3"); const GOLD=Color("#e8b04a"); const CYAN=Color("#62d5ff"); const RED=Color("#ff4d4d"); const GREEN=Color("#52e08e"); const LINE=Color(1,1,1,.13)
var game; var u:=1.0; var lights:=-1; var lights_off:=0.0; var screen:=""; var hud_on:=false; var flash_t:=0.0; var flash_a:=0.0; var flash_s:=""; var flash_c:=TEXT; var toast_s:=""; var toast_t:=0.0; var toast_a:=0.0; var last_place:=0; var rank_y:={}; var map_pts:PackedVector2Array; var time:=0.0
var f7i=ffont("ChakraPetch-700italic"); var f6i=ffont("ChakraPetch-600italic"); var f7=ffont("ChakraPetch-700"); var f6=ffont("ChakraPetch-600"); var f5=ffont("ChakraPetch-500"); var b4=ffont("Barlow-400"); var b5=ffont("Barlow-500")
var hits:=[]; var focus:=0; var load_on:=false; var kbd:=false; var chrome_vp:=[]; var bg_grad:GradientTexture2D; var gauge_bg:GradientTexture2D; var chrome_mat:ShaderMaterial; var layer_map:Control; var chrome:={}; var row_scroll:=0; var prime:=0; var progress:=0.0; var naming:=-1; var typed:=""; var sure:=-1; var back:=Callable(); var photos:={}
static func ffont(n)->Font: return load("res://assets/fonts/"+n+".woff2")
class Chrome extends Label: # chrome lettering: a white-grey-white gradient with a dark edge
	func setup(ui,sz): add_theme_font_override("font",ui.f7i); add_theme_font_size_override("font_size",sz)
func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter=MOUSE_FILTER_STOP; bg_grad=GradientTexture2D.new(); var g=Gradient.new(); g.offsets=PackedFloat32Array([0,.38,.68]); g.colors=PackedColorArray([Color(8/255.,10/255.,14/255.,.94),Color(8/255.,10/255.,14/255.,.7),Color(8/255.,10/255.,14/255.,0)]); bg_grad.gradient=g; bg_grad.width=512; bg_grad.height=4
	gauge_bg=GradientTexture2D.new(); var g2=Gradient.new(); g2.offsets=PackedFloat32Array([0,.985,1]); g2.colors=PackedColorArray([Color(16/255.,20/255.,28/255.,.72),Color(6/255.,8/255.,12/255.,.5),Color(0,0,0,0)]); gauge_bg.gradient=g2; gauge_bg.fill=GradientTexture2D.FILL_RADIAL; gauge_bg.fill_from=Vector2(.5,.5); gauge_bg.fill_to=Vector2(1,.5); gauge_bg.width=512; gauge_bg.height=512
	var sh=Shader.new(); sh.code="shader_type canvas_item; uniform float top; uniform float h; varying float y; void vertex(){ y=VERTEX.y; } void fragment(){ float a=texture(TEXTURE,UV).a; float t=clamp((y-top)/h,0.0,1.0); vec3 c=t<0.36?mix(vec3(1.0),vec3(.933,.945,.961),t/.36):t<0.5?mix(vec3(.933,.945,.961),vec3(.549,.584,.627),(t-.36)/.14):t<.62?mix(vec3(.549,.584,.627),vec3(.851,.871,.898),(t-.5)/.12):mix(vec3(.851,.871,.898),vec3(1.0),(t-.62)/.38); COLOR=vec4(c,a); }"
	for n in ["lap","num","small","pos","sup"]: var l=Label.new(); var m=ShaderMaterial.new(); m.shader=sh; l.material=m; l.add_theme_font_override("font",f7i); l.mouse_filter=MOUSE_FILTER_IGNORE; add_child(l); l.visible=false; chrome[n]=l
	layer_map=MapView.new(); layer_map.ui=self; layer_map.mouse_filter=MOUSE_FILTER_IGNORE; layer_map.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW; add_child(layer_map); var inner=MapInner.new(); inner.ui=self; inner.mouse_filter=MOUSE_FILTER_IGNORE; layer_map.add_child(inner); map_road.show_behind_parent=true; map_road.mouse_filter=MOUSE_FILTER_IGNORE; inner.add_child(map_road); layer_map.visible=false; layer_map.set_meta("in",inner)
class MapView extends Control:
	var ui
	func _draw(): draw_circle(size/2,size.x/2,Color(10/255.,13/255.,19/255.,.82),true,-1,true)
class MapCourse extends Control: # the whole circuit in metres: drawn once, after that only moved and turned
	var of
	var wide:=0.0
	func lay(T,w:float):
		if of==T and absf(w-wide)<.001: return
		of=T
		wide=w
		queue_redraw()
	func _draw():
		if of==null: return
		var pts=PackedVector2Array()
		for i in range(0,of.N+3,3): pts.append(Vector2(of.px[i%of.N],of.pz[i%of.N]))
		draw_polyline(pts,Color(0,0,0,.55),21*wide,true)
		draw_polyline(pts,Color(236/255.,240/255.,246/255.,.85),10.5*wide,true)
class MapInner extends Control:
	var ui
	func _draw(): ui.draw_map(self)
func loading(on): load_on=on; queue_redraw()
func flash(s,c,t): flash_s=s; flash_c=c; flash_t=t
func toast(s): toast_s=s; toast_t=1.4
var seat:=0
var slot:=-1 # file requester: the chosen line
var part:=0 # repair shop: the chosen part
var workshop:CarView
var chart:WorldMap
var where:=-1
func half(i:int): # -1 the whole screen, 0 the upper half, 1 the lower half
	where=i
	anchor_top=.5 if i==1 else 0.0
	anchor_bottom=.5 if i==0 else 1.0
	offset_top=0
	offset_bottom=0
	offset_left=0
	offset_right=0
func me()->int: return game.SECOND if seat==1 else 0
func show_screen(s): screen=s; hud_on=s=="" ; focus=0; prime=0; sure=-1; naming=-1; back=Callable(); hits=[]; row_scroll=0; mouse_filter=MOUSE_FILTER_IGNORE if s=="" else MOUSE_FILTER_STOP
func race_start(): show_screen(""); last_place=0; rank_y={}
func tick(dt):
	time+=dt; if flash_t>0: flash_t-=dt
	if toast_t>0: toast_t-=dt
	flash_a=move_toward(flash_a,1.0 if flash_t>0 else 0.0,dt*4); toast_a=move_toward(toast_a,1.0 if toast_t>0 else 0.0,dt*4)
	if lights_off>0: lights_off-=dt; if lights_off<=0: lights=-1
	beat=not beat
	if beat or not hud_on: queue_redraw() # the dials need no more than half the pictures; the map turns with the road and gets them all
	if hud_on: layer_map.get_meta("in").queue_redraw()
var beat:=false
var map_road:=MapCourse.new()
func txt(f:Font,p:Vector2,s:String,sz:float,c:Color,al:=0,shadow:=0.0)->float:
	var q=maxi(6,int(round(sz))); var w=f.get_string_size(s,0,-1,q).x; var x=p.x-(w if al==2 else w*.5 if al==1 else 0.0); var b=Vector2(x,p.y+f.get_ascent(q)-(f.get_ascent(q)+f.get_descent(q))*.5)
	if shadow>0: draw_string_outline(f,b+Vector2(0,2*u*shadow),s,0,-1,q,int(5*u*shadow)+1,Color(0,0,0,.28*c.a)); draw_string(f,b+Vector2(0,1.5*u),s,0,-1,q,Color(0,0,0,.55*c.a))
	draw_string(f,b,s,0,-1,q,c); return w
func spaced(f:Font,p:Vector2,s:String,sz:float,sp:float,c:Color,al:=0,shadow:=0.0)->float:
	var q=maxi(6,int(round(sz))); var w=0.0; for ch in s: w+=f.get_string_size(ch,0,-1,q).x+sp
	var x=p.x-(w if al==2 else (w-sp)*.5 if al==1 else 0.0); for ch in s: x+=txt(f,Vector2(x,p.y),ch,sz,c,0,shadow)+sp
	return w
func rr(r:Rect2,c:Color,rad:float,border:=Color.TRANSPARENT,bw:=0.0):
	var s=StyleBoxFlat.new(); s.bg_color=c; s.set_corner_radius_all(int(rad)); s.anti_aliasing=true; if bw>0: s.border_color=border; s.set_border_width_all(int(maxf(1,bw)))
	draw_style_box(s,r)
func ch(n,s,x,y,sz,right:=false)->float: # chrome text, returns its width
	var l=chrome[n]; l.visible=hud_on; l.text=s; var q=int(round(sz)); l.add_theme_font_size_override("font_size",q); l.add_theme_constant_override("outline_size",0); var w=f7i.get_string_size(s,0,-1,q).x; l.position=Vector2(x-(w if right else 0.0),y); var a=f7i.get_ascent(q); l.material.set_shader_parameter("top",a*.24); l.material.set_shader_parameter("h",a*.80); l.size=Vector2(w+4,q*1.4)
	var b=l.position+Vector2(0,a); draw_string_outline(f7i,b+Vector2(0,6*u),s,0,-1,q,int(9*u),Color(0,0,0,.16)); draw_string_outline(f7i,b+Vector2(0,3*u),s,0,-1,q,int(4*u),Color(0,0,0,.55)); draw_string_outline(f7i,b,s,0,-1,q,int(4*u),Color(8/255.,10/255.,14/255.,.6)); return w
func _draw():
	u=clampf(size.y/1000.0,.55,1.6); for n in chrome: chrome[n].visible=hud_on
	layer_map.visible=hud_on
	if load_on: draw_loading(); return
	if hud_on: draw_hud()
	hits=[]; match screen:
		"menu": draw_menu()
		"pause": draw_pause()
		"results": Screens.results(self)
		"table": Screens.table(self)
		"rostrum": Screens.rostrum(self)
		"final": Screens.final(self)
		"season": Screens.season(self)
		"map": Screens.map(self)
		"options": Screens.options(self)
		"select": draw_select()
		"disc": Screens.disc(self)
		"repair": Screens.repair(self)
		"save","load": Screens.files(self)
		"bankrupt": draw_bankrupt()
	if chart: chart.visible=screen=="map" and not load_on
	if lights>=0:
		var w=214.0; var r=Rect2(size.x/2-w/2,size.y*.24,w,78); rr(r,Color(10/255.,12/255.,16/255.,.8),18,LINE,1)
		for i in 3:
			var c=r.position+Vector2(22+23+i*62,39); var col=GREEN if lights==4 else RED if i<lights else Color("#2a2d35"); if lights==4 or i<lights: for k in 5: draw_circle(c,24+k*4,Color(col,.10),true,-1,true)
			draw_circle(c,23,col,true,-1,true)
	if toast_a>0:
		var w=420*u; var y=size.y*.17-10*(1-toast_a); for i in 40: var a=minf(1,minf(i,39-i)/8.0); draw_rect(Rect2(size.x/2-w/2+i*w/40,y-20*u,w/40+.5,40*u),Color(lerpf(22,60,i/40.)/255,lerpf(143,192,i/40.)/255,lerpf(208,255,i/40.)/255,.85*a*toast_a))
		spaced(f7i,Vector2(size.x/2,y),toast_s.to_upper(),clampf(size.y*.022,16,24),3,Color(1,1,1,toast_a),1,1.0)
	if flash_a>0: var p=flash_s.to_upper().split("\n"); var fs=clampf(size.y*.06,30,64); spaced(f7i,Vector2(size.x/2,size.y*.30-(fs*.35 if p.size()>1 else 0.0)),p[0],fs,fs*.06,Color(flash_c,flash_a),1,1.6); if p.size()>1: spaced(f7i,Vector2(size.x/2,size.y*.30+fs*.45),p[1],fs*.55,fs*.05,Color(1,1,1,flash_a),1,1.3)
func flagp(v:Vector2)->Vector2: return v+Vector2(0,-3*sin(v.x*.12))
func arc(c,r,a,b,col,w): if b>a+.002: draw_arc(c,r,a,b,maxi(8,int(64*(b-a))),col,w,true)
func draw_hud():
	var p=game.cars[me()]; var st=game.standings(); var place=st.find(p)+1; var L=game.T.L; if game.mode=="race" and not game.solo and last_place and place<last_place: toast("Overtake · P%d"%place)
	last_place=place; var x=30*u; var y=24*u
	# lap, progress, time
	var lap=clampi(p.lap_idx+1,1,3); var w=ch("lap","Lap",x,y-14*u,70*u); var fx=x+w+16*u; var wave=(sin(time*7)*.1) if lap==3 or p.done else 0.0; draw_set_transform(Vector2(fx+7*u,y+60*u),wave,Vector2.ONE*u*1.03); draw_line(Vector2(0,-52),Vector2(0,0),Color("#d9dde2"),3.5,true)
	for i in 10: for j in 5: var a=Vector2(1+i*5.2,-49+j*5.4); draw_colored_polygon(PackedVector2Array([flagp(a),flagp(a+Vector2(5.3,0)),flagp(a+Vector2(5.3,5.5)),flagp(a+Vector2(0,5.5))]),Color("#f4f4f4") if (i+j)%2 else Color("#111111"))
	draw_set_transform(Vector2.ZERO); fx+=78*u; w=ch("num",str(lap),fx,y-14*u,70*u); ch("small","/3",fx+w+2*u,y+21*u,35*u); y+=77*u
	var pr=clampf((3*L if p.done else maxf(0,p.prog))/(3*L),0,1); w=spaced(f5,Vector2(x,y+7*u),"PROGRESSION",12*u,2.6*u,Color(1,1,1,.85),0,.7); spaced(f7,Vector2(x+w+6*u,y+7*u),"%d%%"%int(pr*100),12*u,2.6*u,Color.WHITE,0,.7); y+=21*u; draw_rect(Rect2(x,y,270*u,4*u),Color(1,1,1,.22)); draw_rect(Rect2(x,y,270*u*pr,4*u),GOLD.lerp(Color("#fff1c4"),.35))
	var t=0.0 if game.mode=="count" else p.finish_t if p.done else game.race_t; txt(f7i,Vector2(x,y+36*u),game.fmt(t),38*u,Color.WHITE,0,1.0); txt(f5,Vector2(x,y+68*u),"Best lap "+(game.fmt(p.best) if is_finite(p.best) else "—"),15*u,Color(1,1,1,.85),0,.8)
	# circuit and weather
	var I=game.index[game.selected]
	if game.career: damage_row(Vector2(46*u,size.y-(18+270+38)*u),game.career)
	fuel_gauge(Vector2(312*u,size.y-192*u),p)
	if p.filling: spaced(f7i,Vector2(size.x/2,size.y*.62),"REFUELLING  %d%%"%int(p.fuel),34*u,2*u,GOLD,1,1.2); txt(f5,Vector2(size.x/2,size.y*.62+34*u),"Accelerate to leave",17*u,TEXT,1,1.0)
	spaced(f7,Vector2(size.x/2,35*u),(I.name.to_upper()+("  ·  RACE %d/3"%(mini(2,game.career.next)+1) if game.career else "")) if not game.solo else "PRACTICE",17*u,3.4*u,TEXT,1,1.0); var wt=weather_text(I); var ww=0.0; for c in wt: ww+=f5.get_string_size(c,0,-1,int(12*u)).x+1.9*u
	rr(Rect2(size.x/2-(ww+56*u)/2,53*u,ww+56*u,30*u),Color(10/255.,13/255.,20/255.,.55),15*u); var sc=Vector2(size.x/2-ww/2-3*u,68*u); weather_icon(sc,I,u)
	spaced(f5,Vector2(size.x/2+14*u,68*u),wt,12*u,1.9*u,TEXT,1)
	# stopwatch and position
	if game.solo: chrome["sup"].visible=false; chrome["pos"].visible=false
	else: draw_places(p,st,place,t)
	# rev counter
	var k=270*u/260; var o=Vector2(22*u,size.y-18*u-270*u); var c=o+Vector2(130,130)*k; draw_texture_rect(gauge_bg,Rect2(c-Vector2.ONE*125*k,Vector2.ONE*250*k),false); var A=PI*.75; var S=PI*1.5; var g=p.gear; var rpm=(.8 if game.mode=="count" and p.throttle else .11) if p.v<.5 else game.rpm_of(p.v,g)
	draw_revs(p,k,o,c,A,S,g,rpm)
func fuel_gauge(q:Vector2,p):
	var low=p.fuel<16.0
	var col=RED if low else (Color("#ffb02e") if p.fuel<34.0 else TEXT)
	var on=1.0 if not low or fmod(time,.7)<.45 else .35
	rr(Rect2(q,Vector2(74,172)*u),Color(10/255.,13/255.,18/255.,.66),12*u,LINE,1)
	var b=Rect2(q+Vector2(12,14)*u,Vector2(16,126)*u)
	draw_rect(b,Color(1,1,1,.13))
	var h=b.size.y*p.fuel/100.0
	draw_rect(Rect2(b.position+Vector2(0,b.size.y-h),Vector2(b.size.x,h)),Color(col,on))
	for i in 5: draw_line(b.position+Vector2(b.size.x+3*u,b.size.y*i/4.0),b.position+Vector2(b.size.x+(10 if i%2==0 else 7)*u,b.size.y*i/4.0),Color(1,1,1,.7),1.5*u,true)
	txt(f6i,b.position+Vector2(b.size.x+20*u,2*u),"F",14*u,TEXT,1)
	txt(f6i,b.position+Vector2(b.size.x+20*u,b.size.y-2*u),"E",14*u,RED,1)
	var c=b.position+Vector2(b.size.x+20*u,b.size.y*.5) # a petrol pump
	var w=1.6*u
	draw_rect(Rect2(c+Vector2(-7,-9)*u,Vector2(10,18)*u),Color(col,on),false,w)
	draw_rect(Rect2(c+Vector2(-5,-6)*u,Vector2(6,5)*u),Color(col,on))
	draw_polyline(PackedVector2Array([c+Vector2(3,-6)*u,c+Vector2(7,-3)*u,c+Vector2(7,5)*u,c+Vector2(3,5)*u]),Color(col,on),w,true)
	spaced(f5,q+Vector2(37,156)*u,"%d%%"%int(ceil(p.fuel)),13*u,1*u,Color(col,on),1)
func draw_places(p,st:Array,place:int,t:float):
	var rx=size.x-30*u; var sw=ch("sup",game.nth(place),rx,12*u,46*u,true); var pw=ch("pos",str(place),rx-sw-3*u,-12*u,104*u,true); var c=Vector2(rx-sw-pw-10*u-40*u,68*u); var k=1.13*u
	for q in [[Vector2(-5,-41),Vector2(10,8)]]: rr(Rect2(c+q[0]*k,q[1]*k),Color("#c9ced6"),2*k,Color("#1b1d21"),1.5*k)
	draw_circle(c+Vector2(0,3*u),28.5*k,Color(0,0,0,.4),true,-1,true); draw_circle(c,28.2*k,Color("#1b1d21"),true,-1,true); draw_circle(c,26*k,Color("#b9bfc8"),true,-1,true); draw_circle(c-Vector2(0,2*k),23.5*k,Color("#e8ebef"),true,-1,true); draw_circle(c,21*k,Color("#f3f4f1"),true,-1,true); for i in 12: var d=Vector2.from_angle(i*PI/6); draw_line(c+d*(18 if i%3 else 16)*k,c+d*20*k,Color("#2a2d33"),1.6*k,true)
	var ha=fmod(t,60)*TAU/60; var hd=Vector2(sin(ha),-cos(ha)); draw_line(c-hd*3*k,c+hd*17*k,Color("#c8171e"),2.4*k,true); draw_circle(c,2.6*k,Color("#1b1d21"),true,-1,true)
	# ranking
	var rows=6 if where<0 else 4; var rh=31*u; var top=122*u; var x0=rx-270*u; var s0=clampi(place-1-rows/3,0,20-rows)
	for i in range(s0,s0+rows):
		var o=st[i]; var vy=(i-s0)*rh; if not rank_y.has(o): rank_y[o]=vy
		rank_y[o]=lerpf(rank_y[o],vy,.18); var r=Rect2(x0,top+rank_y[o],270*u,28*u); var my=r.position.y+14*u; if o==p: draw_rect(r,Color("#2aa8e8"))
		else: draw_rect(r,Color(10/255.,13/255.,20/255.,.62))
		draw_rect(Rect2(r.position,Vector2(30*u,28*u)),Color("#0a2a42") if o==p else GOLD if i==0 else Color("#f4f6f9")); txt(f7,Vector2(x0+15*u,my),str(i+1),14*u,Color.WHITE if o==p else Color("#111111"),1); draw_rect(Rect2(x0+30*u,r.position.y,3*u,28*u),o.hex); txt(f6,Vector2(x0+43*u,my),o.name,14*u,Color.WHITE if o==p else Color("#e9edf3"))
		if o!=p: var gp=(o.prog-p.prog)/maxf(p.v,25); txt(f5,Vector2(rx-10*u,my),("−" if gp>=0 else "+")+"%.1f"%absf(gp),12*u,MUTED,2)
	for o in rank_y.keys(): if not (o in st.slice(s0,s0+rows)): rank_y.erase(o)
func draw_revs(p,k:float,o:Vector2,c:Vector2,A:float,S:float,g:int,rpm:float):
	arc(c,112*k,A,A+S,Color(1,1,1,.16),10*k); arc(c,112*k,A+S*.833,A+S,Color(1,59/255.,59/255.,.85),10*k); var fr=rpm*8.6/9
	for i in 48:
		var a0=i/48.0; if a0>fr: break
		var col=Color("#ff4040") if rpm>.9 else Color.WHITE.lerp(Color("#ffe27a"),a0/.7) if a0<.7 else Color("#ffe27a").lerp(Color("#ffb02e"),(a0-.7)/.3); draw_arc(c,112*k,A+S*a0,A+S*minf(fr,a0+1/48.0)+.004,6,col,10*k,true)
	arc(c,124*k,A,A+S,Color(1,1,1,.12),3*k); arc(c,124*k,A,A+S*p.turbo/100,Color("#ff9a2e"),3*k)
	for i in 19: var d=Vector2.from_angle(A+S*i/18); var mj=i%2==0; draw_line(c+d*(93 if mj else 99)*k,c+d*105*k,Color("#ff5050") if i>=15 else Color(1,1,1,.85),(3.0 if mj else 1.6)*k,true); if mj: txt(f6i,c+d*80*k,str(i/2),15*k,Color.WHITE,1)
	if p.manual: spaced(f5,Vector2(o.x+135*u,o.y+72*u),"MANUAL",10*u,2*u,Color(1,1,1,.6),1)
	txt(f7i,Vector2(o.x+135*u,o.y+126*u),"N" if p.v<.5 and not p.manual else str(g),80*u,Color("#ff5050") if p.manual and rpm>.93 and g<6 else Color.WHITE,1); txt(f7i,Vector2(o.x+135*u,o.y+206*u),str(int(round(p.v*3.6))),40*u,Color.WHITE,1); spaced(f5,Vector2(o.x+135*u,o.y+235*u),"km/h",11*u,3.3*u,Color(1,1,1,.75),1)
	# map frame
	var ms=236*u; var mp=Vector2(size.x-28*u-ms,size.y-24*u-ms); layer_map.position=mp; layer_map.size=Vector2.ONE*ms; layer_map.get_meta("in").size=Vector2.ONE*ms; c=mp+Vector2.ONE*ms/2; draw_circle(c,ms/2+6*u,Color(0,0,0,.25),true,-1,true); draw_arc(c,ms/2+u,0,TAU,96,Color(1,1,1,.8),2*u,true)
func draw_map(q:Control):
	var T=game.T; var S=q.size.x; var k=S/460.0; var R=S/2; var cy=R+55*k; var p=game.cars[me()]; var P=p.node.position; var rot=-PI/2-atan2(p.fwd.z,p.fwd.x); var z=R/330.0
	for r in [.33,.66]: q.draw_arc(Vector2(R,cy),R*r,0,TAU,64,Color(1,1,1,.07),2*k,true)
	map_road.lay(T,k/z); map_road.scale=Vector2.ONE*z; map_road.rotation=rot; map_road.position=Vector2(R,cy)-Vector2(P.x,P.z).rotated(rot)*z
	q.draw_set_transform(Vector2(R,cy),rot); var i0=int(T.wrap(p.prog)/T.step); var a=PackedVector2Array(); for j in range(0,151,2): var i=(i0+j)%T.N; a.append(Vector2(T.px[i]-P.x,T.pz[i]-P.z)*z)
	var pl=PackedVector2Array(); var ps=Pits.side(T)*22.0
	for j in 13: var f=T.frame(lerpf(Pits.FROM,Pits.TO,j/12.0)); pl.append(Vector2(f.p.x+f.r.x*ps-P.x,f.p.z+f.r.z*ps-P.z)*z)
	q.draw_polyline(pl,Color("#3aa0ff"),6*k,true)
	q.draw_polyline(a,Color("#ffd23f"),9*k,true); for c in game.field: if c!=p: var o=Vector2(c.node.position.x-P.x,c.node.position.z-P.z)*z; q.draw_circle(o,11.5*k,Color(0,0,0,.8),true,-1,true); q.draw_circle(o,9*k,c.hex,true,-1,true)
	q.draw_set_transform(Vector2(R,cy)); var ar=PackedVector2Array([Vector2(0,-19)*k,Vector2(13,14)*k,Vector2(0,7)*k,Vector2(-13,14)*k]); q.draw_colored_polygon(ar,Color.WHITE); ar.append(ar[0]); q.draw_polyline(ar,Color("#168fd0"),4*k,true); q.draw_set_transform(Vector2.ZERO)
	var n=Vector2(R,R)+Vector2.from_angle(-PI/2+rot)*(R-30*k); q.draw_circle(n,19*k,Color(0,0,0,.6),true,-1,true); var fs=int(24*k); var w=f7i.get_string_size("N",0,-1,fs).x; q.draw_string(f7i,n+Vector2(-w/2,fs*.36),"N",0,-1,fs,Color.WHITE)
# ---------- menus ----------
func hit(r:Rect2,f:Callable,rad:=12.0)->bool:
	hits.append([r,f]); var i=hits.size()-1; var hov=r.has_point(get_local_mouse_position()); if i==focus and kbd: var s=StyleBoxFlat.new(); s.draw_center=false; s.border_color=CYAN; s.set_border_width_all(3); s.set_corner_radius_all(int(rad+4)); draw_style_box(s,r.grow(5))
	return hov
func button(x,y,s,pri,f)->float:
	var w=-2.0; for c in s.to_upper(): w+=f7.get_string_size(c,0,-1,15).x+2
	w+=52; var r=Rect2(x,y,w,48); var hov=hit(r,f); if hov: r.position.y-=2
	if pri: prime=hits.size()-1
	rr(r,GOLD.lightened(.12 if hov else 0.0) if pri else Color(1,1,1,.12 if hov else .08),12,LINE,0 if pri else 1); spaced(f7,r.get_center(),s.to_upper(),15,2,Color("#17120a") if pri else TEXT,1); return w
func bwidth(s)->float:
	var w=50.0; for c in s.to_upper(): w+=f7.get_string_size(c,0,-1,15).x+2
	return w
func buttons_center(y,list):
	var tot=-10.0; for b in list: tot+=bwidth(b[0])+10
	var x=size.x/2-tot/2; for b in list: x+=button(x,y,b[0],b[1],b[2])+10
func wrap_text(f:Font,p:Vector2,s:String,sz:int,c:Color,w:float,lh:float)->float:
	var line=""; var y=p.y; for word in s.split(" "):
		var n=(line+" "+word).strip_edges(); if f.get_string_size(n,0,-1,sz).x>w: txt(f,Vector2(p.x,y+lh/2),line,sz,c); y+=lh; line=word
		else: line=n
	txt(f,Vector2(p.x,y+lh/2),line,sz,c); return y+lh
func draw_menu():
	draw_texture_rect(bg_grad,Rect2(Vector2.ZERO,size),false); var x=clampf(size.x*.06,20,90); var fs=clampf(size.x*.08,46,92); var tot=fs*1.76+16+20+26+26+78+30+26+48+30+7*29+46+48; var y=maxf(10,(size.y-tot)/2)
	spaced(f6,Vector2(x,y+8),"V12 SUPERCAR CHAMPIONSHIP",13,4,GOLD); y+=26; spaced(f7,Vector2(x,y+fs*.44),"XJ",fs,1,TEXT); y+=fs*.88; var q=int(fs); var X=x; for c in "220": draw_string_outline(f7,Vector2(X,y+fs*.44+f7.get_ascent(q)-(f7.get_ascent(q)+f7.get_descent(q))/2),c,0,-1,q,3,TEXT); X+=f7.get_string_size(c,0,-1,q).x+1
	hollow(x,y+fs*.44,"220",q); y+=fs*.88+16; y=wrap_text(b4,Vector2(x,y),"Six makes, 12 countries and 36 races for the title. Watch your fuel, keep the car in one piece, brake early in the rain, and save your turbo for the straights.",17,MUTED,380,25.5)+26
	spaced(f5,Vector2(x,y+8),"PAINT",11,2,MUTED); spaced(f5,Vector2(x+62,y+8),game.PAINTS[game.paint_idx][0],13,1,TEXT); y+=26
	for i in game.PAINTS.size():
		var p=game.PAINTS[i]; var c=Vector2(x+14+(i%12)*34,y+14+(i/12)*34); var sel=i==game.paint_idx; hit(Rect2(c-Vector2(14,14),Vector2(28,28)),func(): game.set_paint(i),14)
		if sel: draw_circle(c,16,TEXT,true,-1,true)
		draw_circle(c,13.4,Color(p[1]),true,-1,true)
		draw_arc(c,13.4,0,TAU,40,Color(1,1,1,.28),1,true)
		if p.size()>6: draw_arc(c,11.2,-.5,2.4,20,Color(Color(p[6]),.8),4,true)
		if p[4]>.0: draw_circle(c-Vector2(0,5),6,Color(1,1,1,.16),true,-1,true)
	y+=78
	var bxx=x; bxx+=button(bxx,y,"Championship",true,func(): game.open_select(false))+10; bxx+=button(bxx,y,"Quick race",false,func(): game.open_select(true))+10; bxx+=button(bxx,y,"Load game",false,func(): game.open_files(false,"menu"))+10; bxx+=button(bxx,y,"Options",false,func(): show_screen("options"))+10; bxx+=button(bxx,y,"Track editor",false,func(): game.open_editor())+10; button(bxx,y,"Quit",false,func(): game.bye()); y+=78
	for r in [["↑ ↓","Accelerate / brake"],["← →","Steer"],["Shift","Turbo boost"],["C","Chase or bonnet camera"],["M","Mute sound"],["P / Esc","Pause"],["F11","Full screen or window"]]:
		var kw=keyw(r[0]); rr(Rect2(x,y,kw,23),Color.TRANSPARENT,6,LINE,1); keycap(Vector2(x+8,y+11.5),r[0]); txt(b4,Vector2(x+104,y+11.5),r[1],14,MUTED); y+=29
	y+=18
	for l in ["Car model: \"Jaguar XJ220\" by Mona x Supercars (sketchfab.com), licensed under CC BY 4.0.","Buildings and palms by their makers on sketchfab.com, CC BY 4.0, modified. Full list in CREDITS.md."]:
		txt(b4,Vector2(x,y),l,12,Color(MUTED,.8)); y+=17
func hollow(x,y,s,q): # the inside of the outlined 220 stays see-through dark, like the original
	for c in s: draw_string(f7,Vector2(x,y+f7.get_ascent(q)-(f7.get_ascent(q)+f7.get_descent(q))/2),c,0,-1,q,Color("#14171d")); x+=f7.get_string_size(c,0,-1,q).x+1
func keyw(s)->float: return 16.0+(30.0 if s.length()==3 and s[1]==" " else f5.get_string_size(s,0,-1,12).x)
func keycap(p,s):
	if s.length()==3 and s[1]==" ": for i in 2: var d={"↑":Vector2.UP,"↓":Vector2.DOWN,"←":Vector2.LEFT,"→":Vector2.RIGHT}[s[i*2]]; var c=p+Vector2(6+i*18,0); draw_line(c-d*5,c+d*4,TEXT,1.4,true); draw_polyline(PackedVector2Array([c+d*5+(-d+d.orthogonal())*3.6,c+d*5,c+d*5+(-d-d.orthogonal())*3.6]),TEXT,1.4,true)
	else: txt(f5,p,s,12,TEXT)
func shade(): draw_rect(Rect2(Vector2.ZERO,size),Color(8/255.,10/255.,14/255.,.78))
func draw_pause():
	shade(); var y=size.y/2-75; spaced(f7,Vector2(size.x/2,y+20),"PAUSED",40,2,TEXT,1); txt(b4,Vector2(size.x/2,y+58),"Press Esc to resume",16,MUTED,1); buttons_center(y+92,[["Resume",true,game.resume],["Restart",false,game.restart],["Quit to menu",false,game.to_menu],["Quit to Windows",false,func(): game.bye()]])
func _gui_input(e):
	if screen=="map" and chart and chart.get_rect().has_point(e.position if e is InputEventMouse else Vector2(-1,-1)):
		if e is InputEventMouseMotion and e.button_mask&1: chart.drag(e.relative); accept_event(); return
		if e is InputEventMouseButton and e.pressed and e.button_index in [4,5]: chart.wheel(1.15 if e.button_index==4 else 1/1.15); accept_event(); return
	if e is InputEventMouseMotion: kbd=false
	if e is InputEventMouseButton and e.pressed and e.button_index==1:
		for h in hits: if h[0].has_point(e.position): h[1].call_deferred(); accept_event(); return
func _input(e):
	if e is InputEventKey and e.pressed and naming>=0: type_key(e); get_viewport().set_input_as_handled(); return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE and back.is_valid(): back.call_deferred(); get_viewport().set_input_as_handled(); return
	if screen=="" or not (e is InputEventKey) or not e.pressed or hits.is_empty(): return
	var d=0; match e.keycode:
		KEY_RIGHT,KEY_DOWN,KEY_TAB: d=1
		KEY_LEFT,KEY_UP: d=-1
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
			if e.echo: return
			var i=focus; if not kbd: i=prime
			hits[mini(i,hits.size()-1)][1].call_deferred(); get_viewport().set_input_as_handled(); return
	if d!=0:
		if not kbd: kbd=true; focus=prime
		else: focus=posmod(focus+d,hits.size())
		get_viewport().set_input_as_handled()
# ---------- weather in words and pictures ----------
func weather_text(I)->String:
	var w={"clear":"Clear","fog":"Fog","rain":"Rain","snow":"Snow","sand":"Sandstorm","wind":"Sidewinds"}[I.weather]
	if I.night: w="Night · "+w
	return w.to_upper()+" · %d°C"%I.temp
func weather_icon(c:Vector2,I,k:float):
	var y=Color("#ffd23f")
	var b=Color("#9fd4ff")
	match I.weather:
		"clear":
			if I.night: draw_arc(c,6*k,.6,TAU-.9,20,y,1.8*k,true); return
			draw_arc(c,3.6*k,0,TAU,20,y,1.6*k,true)
			for i in 8:
				var d=Vector2.from_angle(i*PI/4)
				draw_line(c+d*6.3*k,c+d*8.4*k,y,1.6*k,true)
		"rain":
			draw_line(c+Vector2(-7,-3)*k,c+Vector2(7,-3)*k,Color.WHITE,4*k,true)
			for i in 3: draw_line(c+Vector2(-4+i*4,1)*k,c+Vector2(-6+i*4,7)*k,b,1.6*k,true)
		"snow":
			for i in 3:
				var d=Vector2.from_angle(i*PI/3)*7*k
				draw_line(c-d,c+d,Color.WHITE,1.6*k,true)
		"fog":
			for i in 3: draw_line(c+Vector2(-7+i%2*2,-4+i*4)*k,c+Vector2(7-i%2*3,-4+i*4)*k,Color(.8,.84,.88),1.8*k,true)
		_:
			var q=Color("#e8b66a") if I.weather=="sand" else b
			for i in 3: draw_line(c+Vector2(-7+i*2,-4+i*4)*k,c+Vector2(4+i*2,-4+i*4)*k,q,1.8*k,true)
func photo(i:int)->Texture2D:
	if not photos.has(i): photos[i]=load("res://assets/cards/%02d.jpg"%i) if ResourceLoader.exists("res://assets/cards/%02d.jpg"%i) else null
	return photos[i]
func picture(r:Rect2,i:int,dim:=1.0): # a photograph filling the frame, whatever its proportions
	var t=photo(i)
	if t==null:
		draw_rect(r,Color("#1a2230"))
		return
	var s=t.get_size()
	var k=maxf(r.size.x/s.x,r.size.y/s.y)
	var q=r.size/k
	draw_texture_rect_region(t,r,Rect2((s-q)*.5,q),Color(dim,dim,dim))
func outline(r:Rect2,pts:PackedVector2Array,w:float): # the course drawn over the picture
	var a=Vector2(1e9,1e9)
	var b=-a
	for p in pts:
		a=a.min(p)
		b=b.max(p)
	var k=minf(r.size.x/(b.x-a.x),r.size.y/(b.y-a.y))
	var o=r.get_center()-(a+b)*.5*k
	var q=PackedVector2Array()
	for p in pts: q.append(p*k+o)
	q.append(q[0])
	draw_polyline(q,Color(0,0,0,.55),w*2.4,true)
	draw_polyline(q,TEXT,w,true)
	draw_rect(Rect2(q[0]-Vector2(4,4),Vector2(8,8)),GOLD)
func draw_loading():
	var i=clampi(game.selected_next if game.selected_next>=0 else game.selected,0,35)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#0a0c11"))
	if game.index.is_empty():
		spaced(f5,size/2,"BUILDING CIRCUIT…",16,4,MUTED,1)
		return
	i=game.loading_i if game.loading_i>=0 else i
	var I=game.info(i)
	picture(Rect2(Vector2.ZERO,size),i,.42)
	# the course from above, turning while the circuit is built, with what the driver has to know
	Screens.plan(self,Rect2(size.x/2-560,size.y/2-430,1120,300),I,time)
	spaced(f6,Vector2(size.x/2,size.y/2-70),I.country.to_upper(),15,5,GOLD,1)
	spaced(f7,Vector2(size.x/2,size.y/2-24),I.name.to_upper(),46,3,TEXT,1,1.0)
	txt(b4,Vector2(size.x/2,size.y/2+24),I.note,18,TEXT,1,.8)
	weather_icon(Vector2(size.x/2-120,size.y/2+126),I,1.3)
	spaced(f5,Vector2(size.x/2+12,size.y/2+126),"%s · %.1f KM"%[weather_text(I),I.km],13,1.5,TEXT,1)
	spaced(f5,Vector2(size.x/2,size.y/2+76),"BUILDING CIRCUIT…",13,4,MUTED,1)
	var w=320.0
	draw_rect(Rect2(size.x/2-w/2,size.y/2+98,w,3),Color(1,1,1,.18))
	draw_rect(Rect2(size.x/2-w/2,size.y/2+98,w*progress,3),GOLD)
static func dollars(n:int)->String:
	var s=str(absi(n))
	var o=""
	while s.length()>3:
		o=","+s.right(3)+o
		s=s.left(-3)
	return ("-" if n<0 else "")+"$"+s+o
func head(y:float,t:String,sub:String)->float:
	spaced(f7,Vector2(size.x/2,y+18),t.to_upper(),36,2,TEXT,1)
	txt(b4,Vector2(size.x/2,y+52),sub,16,MUTED,1)
	return y+80
func purse(): # bank balance, top right
	if game.career==null: return
	var r=Rect2(size.x-250,22,220,56)
	rr(r,Color(13/255.,16/255.,23/255.,.8),12,LINE,1)
	spaced(f5,Vector2(r.position.x+16,r.position.y+16),"BANK",11,2,MUTED)
	txt(f7,Vector2(r.position.x+16,r.position.y+38),dollars(game.career.money),20,GOLD if game.career.money>=0 else RED)
# ---------- countries and circuits ----------
func card(r:Rect2,f:Callable,i:int,sel:bool)->Rect2:
	var hov=hit(r,f,14)
	if hov: r.position.y-=3
	rr(r,Color(24/255.,29/255.,40/255.,.95) if hov or sel else Color(13/255.,16/255.,23/255.,.85),14,GOLD if sel else LINE,2 if sel else 1)
	var p=Rect2(r.position+Vector2(8,8),Vector2(r.size.x-16,(r.size.x-16)*.52))
	picture(p,i,1.0 if hov or sel else .86)
	return p
func draw_select(): Screens.select(self)
func key_button(r:Rect2,s:String,on:bool,f:Callable):
	var hov=hit(r,f,8)
	rr(r,Color("#2c323d") if hov else Color("#232832"),8,Color("#5dffc3") if on else Color(0,0,0,.6),2)
	draw_rect(Rect2(r.position+Vector2(6,2),Vector2(r.size.x-12,1)),Color(1,1,1,.12))
	spaced(f7,r.get_center(),s,15,1.5,Color("#5dffc3") if on else TEXT,1)
# ---------- repairs ----------
const LAMP=[Color("#52e08e"),Color("#f2c12e"),Color("#ff4d4d")]
func part_icon(i:int,c:Vector2,r:float,col:Color):
	var w=maxf(1.4,r*.13)
	var P=func(a:Array): # a line through points given in shares of r
		var q=PackedVector2Array()
		for p in a: q.append(c+Vector2(p[0],p[1])*r)
		draw_polyline(q,col,w,true)
	match i:
		0: # engine block
			P.call([[-.7,-.2],[-.4,-.2],[-.4,-.5],[.35,-.5],[.35,-.2],[.7,-.2],[.7,.35],[.35,.35],[.35,.6],[-.4,.6],[-.7,.3],[-.7,-.2]])
			P.call([[-.2,-.8],[.2,-.8]])
			P.call([[0,-.8],[0,-.5]])
		1: # turbo
			draw_arc(c,r*.5,.2,TAU-.3,28,col,w,true)
			P.call([[.5,-.1],[.5,-.75],[.85,-.75]])
			for q in 5: draw_line(c+Vector2.from_angle(q*TAU/5)*r*.12,c+Vector2.from_angle(q*TAU/5+.5)*r*.36,col,w,true)
		2: # gear lever
			P.call([[-.6,-.55],[-.6,.55]])
			P.call([[0,-.55],[0,.55]])
			P.call([[.6,-.55],[.6,0],[-.6,0]])
			for q in [[-.6,-.6],[0,-.6],[.6,-.6],[-.6,.6],[0,.6]]: draw_circle(c+Vector2(q[0],q[1])*r,r*.13,col,true,-1,true)
		3: # brake disc
			draw_arc(c,r*.7,0,TAU,32,col,w,true)
			draw_arc(c,r*.25,0,TAU,20,col,w,true)
			for q in 8: draw_circle(c+Vector2.from_angle(q*TAU/8)*r*.47,r*.06,col,true,-1,true)
			draw_arc(c,r*.88,-.6,.6,12,col,w*2.2,true)
		4: # spring
			P.call([[-.4,-.75],[.4,-.75]])
			P.call([[0,-.75],[-.4,-.5],[.4,-.25],[-.4,0],[.4,.25],[-.4,.5],[0,.75]])
			P.call([[-.4,.75],[.4,.75]])
		5: # steering wheel
			draw_arc(c,r*.72,0,TAU,32,col,w*1.3,true)
			draw_circle(c,r*.17,col,true,-1,true)
			for a in [0.0,PI,PI*.5]: draw_line(c,c+Vector2.from_angle(a)*r*.72,col,w,true)
		6: # tyre
			draw_arc(c,r*.66,0,TAU,32,col,w*2.6,true)
			draw_arc(c,r*.32,0,TAU,20,col,w,true)
		7: # bodywork
			P.call([[-.9,.25],[-.85,0],[-.45,-.08],[-.15,-.38],[.3,-.38],[.55,-.05],[.9,.05],[.9,.25],[-.9,.25]])
			for q in [-.5,.52]: draw_circle(c+Vector2(q,.3)*r,r*.18,col,true,-1,true)
func damage_row(p:Vector2,C): # small warning lamps during the race
	rr(Rect2(p+Vector2(-18,-17)*u,Vector2(267,34)*u),Color(10/255.,13/255.,18/255.,.66),17*u,LINE,1)
	for i in 8:
		var s=Career.state(C.healths[seat][i])
		var blink=.55+.45*sin(time*8) if s==2 else 1.0
		part_icon(i,p+Vector2(i*33*u,0),11*u,Color(LAMP[s],(.85 if s==0 else 1.0)*blink))
func type_key(e:InputEventKey):
	match e.keycode:
		KEY_ESCAPE: naming=-1
		KEY_BACKSPACE: typed=typed.left(-1)
		KEY_ENTER,KEY_KP_ENTER:
			if not e.echo:
				if naming>=100: # a driver's name
					if typed.strip_edges()!="": game.drivers[naming-100].name=typed.strip_edges()
					game.options_changed()
				else: game.save_game(naming,typed)
				naming=-1
		_: if e.unicode>=32 and typed.length()<(10 if naming>=100 else 12): typed+=char(e.unicode)
func draw_bankrupt():
	shade()
	var y=size.y/2-110
	spaced(f7,Vector2(size.x/2,y+20),"BANKRUPT",44,3,RED,1)
	txt(b4,Vector2(size.x/2,y+68),"There is no money left to travel to another race. The team is sold, and so is the car.",17,TEXT,1)
	var C=game.career
	if C: txt(b4,Vector2(size.x/2,y+98),"Races: %d · Won: %d"%[C.races,C.won],15,MUTED,1)
	back=game.to_menu
	buttons_center(y+132,[["New season",true,game.new_season],["Load game",false,func(): game.open_files(false,"menu")],["Main menu",false,game.to_menu]])
