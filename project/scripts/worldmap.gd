class_name WorldMap extends Control
# the big map for choosing the next country: drag to move it, the wheel to zoom; flashing marks are open, chequered flags are done
var ui
var land:Control
var marks:Control
var mid:=Vector2(15,-24) # the place in the middle, in degrees (y points down)
var zoom:=5.2 # pixels per degree
class Land extends Control:
	static var pieces=null
	var fill:=Color("#2c3a33")
	var line:=Color("#7f9284")
	var per:=1.0
	func _draw():
		if pieces==null: pieces=FileAccess.open("res://data/world.bin",FileAccess.READ).get_var()
		for p in pieces:
			if p[1].size()>0: RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),p[1],p[0],PackedColorArray([fill]))
			var q=p[0].duplicate()
			q.append(q[0])
			draw_polyline(q,line,.22*per,true)
class Marks extends Control:
	var map
	func _draw(): map.draw_marks(self)
func _init():
	clip_contents=true
	mouse_filter=MOUSE_FILTER_IGNORE
	land=Land.new()
	land.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(land)
	marks=Marks.new()
	marks.map=self
	marks.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(marks)
func spot(c:int)->Vector2:
	var p=Career.PLACE[c]
	return size*.5+(Vector2(p[1],-p[0])-mid)*zoom
func show_at(r:Rect2):
	position=r.position
	size=r.size
	marks.size=size
	mid.x=clampf(mid.x,-150,165)
	mid.y=clampf(mid.y,-68,42)
	land.scale=Vector2.ONE*zoom
	land.position=size*.5-mid*zoom
	marks.queue_redraw()
func center(c:int): mid=Vector2(Career.PLACE[c][1],-Career.PLACE[c][0])
func drag(d:Vector2): mid-=d/zoom
func wheel(f:float): zoom=clampf(zoom*f,4.0,26.0)
func draw_marks(q:Control):
	var C=ui.game.career
	if C==null: return
	for x in range(-180,181,30): q.draw_line(Vector2(size.x*.5+(x-mid.x)*zoom,0),Vector2(size.x*.5+(x-mid.x)*zoom,size.y),Color(1,1,1,.045),1)
	for y in range(-90,91,30): q.draw_line(Vector2(0,size.y*.5+(y-mid.y)*zoom),Vector2(size.x,size.y*.5+(y-mid.y)*zoom),Color(1,1,1,.045),1)
	var here=spot(C.at)
	if ui.game.picked>=0 and ui.game.picked!=C.at: # the flight
		var a=here
		var b=spot(ui.game.picked)
		var pts=PackedVector2Array()
		for i in 33:
			var t=i/32.0
			pts.append(a.lerp(b,t)-Vector2(0,sin(t*PI)*a.distance_to(b)*.16))
		q.draw_polyline(pts,Color(ui.GOLD,.55),2.5,true)
		q.draw_circle(pts[int(fmod(ui.time*14.0,33.0))],5,ui.GOLD,true,-1,true)
	for c in Career.COUNTRIES.size():
		var p=spot(c)
		var nm=Career.COUNTRIES[c]
		if not C.open(c): # chequered flag
			q.draw_line(p,p-Vector2(0,30),Color("#d9dde2"),2.5,true)
			for i in 6: for j in 4: q.draw_rect(Rect2(p+Vector2(1+i*4,-30+j*4),Vector2(4,4)),Color("#f4f4f4") if (i+j)%2 else Color("#111111"))
		else:
			var on=c==ui.game.picked
			var beat=.5+.5*sin(ui.time*6.0+c)
			q.draw_circle(p,9+beat*7,Color(ui.GOLD if on else ui.CYAN,.30*beat),true,-1,true)
			q.draw_circle(p,7,Color(ui.GOLD if on else ui.CYAN,1.0 if on or beat>.35 else .35),true,-1,true)
			q.draw_arc(p,7,0,TAU,24,Color(0,0,0,.7),1.5,true)
		var w=ui.f6.get_string_size(nm,0,-1,14).x
		q.draw_string_outline(ui.f6,p+Vector2(-w/2,22),nm,0,-1,14,5,Color(0,0,0,.7))
		q.draw_string(ui.f6,p+Vector2(-w/2,22),nm,0,-1,14,ui.TEXT if C.open(c) else ui.MUTED)
	q.draw_arc(here,14,0,TAU,30,ui.TEXT,2,true)
