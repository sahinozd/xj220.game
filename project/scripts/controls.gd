class_name Controls
# How each of the two players steers: keyboard, mouse or gamepad, automatic or manual gears, and how sharply the car answers.
const METHODS=["Keyboard","Mouse","Joystick 1","Joystick 2"]
const GEARBOX=["Automatic","Manual"]
const THROTTLE=["Up","Fire"]
const SENS=["Low","Medium","High"]
const RATE=[4.5,7.0,10.5] # how fast the wheels follow
var name:="Player"
var method:=0
var gearbox:=0
var throttle:=0
var sens:=1
var seat:=0 # 0 = player one, 1 = player two
var mouse_x:=0.0 # the wheel as the mouse has turned it, -1..1
var down:={} # gear buttons that are still held
func _init(s:=0):
	seat=s
	if s==1: name="Player 2"
func keep()->Dictionary: return {"name":name,"method":method,"gearbox":gearbox,"throttle":throttle,"sens":sens}
func take(d:Dictionary):
	name=str(d.get("name",name)).left(10)
	method=clampi(int(d.get("method",method)),0,3)
	gearbox=clampi(int(d.get("gearbox",0)),0,1)
	throttle=clampi(int(d.get("throttle",0)),0,1)
	sens=clampi(int(d.get("sens",1)),0,2)
func turned(px:float,width:float): # mouse moved sideways
	if method==1: mouse_x=clampf(mouse_x+px/maxf(300.0,width)*[2.2,3.2,4.6][sens],-1.0,1.0)
static func k(a:int)->bool: return Input.is_physical_key_pressed(a)
func once(id:String,on:bool)->bool: # true only at the moment a button goes down
	var was=down.get(id,false)
	down[id]=on
	return on and not was
# fills in what the driver wants; two = both players share the keyboard
func read(c,two:bool,dt:float):
	var up:=false
	var br:=false
	var st:=0.0
	var tb:=false
	var g_up:=false
	var g_dn:=false
	var arrows=seat==0 or not two
	var wasd=seat==1 or not two
	match method:
		0:
			if arrows:
				up=k(KEY_UP)
				br=k(KEY_DOWN)
				st+=float(k(KEY_RIGHT))-float(k(KEY_LEFT))
				tb=k(KEY_ENTER) or k(KEY_KP_0)
				g_up=k(KEY_PERIOD)
				g_dn=k(KEY_COMMA)
			if wasd:
				up=up or k(KEY_W)
				br=br or k(KEY_S)
				st+=float(k(KEY_D))-float(k(KEY_A))
				tb=tb or k(KEY_SHIFT) or k(KEY_SPACE)
				g_up=g_up or k(KEY_E)
				g_dn=g_dn or k(KEY_Q)
			st=clampf(st,-1,1)
		1:
			up=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			br=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
			tb=Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) or (k(KEY_SPACE) or k(KEY_SHIFT) if not two else false)
			g_up=k(KEY_E) and not two
			g_dn=k(KEY_Q) and not two
			st=mouse_x
			mouse_x=move_toward(mouse_x,0.0,dt*.35) # the wheel slowly centres itself
		_:
			var p=method-2
			var y=Input.get_joy_axis(p,JOY_AXIS_LEFT_Y)
			var x=Input.get_joy_axis(p,JOY_AXIS_LEFT_X)
			st=signf(x)*pow(clampf((absf(x)-.12)/.85,0,1),1.35)
			if Input.is_joy_button_pressed(p,JOY_BUTTON_DPAD_LEFT): st=-1.0
			if Input.is_joy_button_pressed(p,JOY_BUTTON_DPAD_RIGHT): st=1.0
			var fire=Input.is_joy_button_pressed(p,JOY_BUTTON_A)
			var su=y<-.5 or Input.is_joy_button_pressed(p,JOY_BUTTON_DPAD_UP)
			var sd=y>.5 or Input.is_joy_button_pressed(p,JOY_BUTTON_DPAD_DOWN)
			var pull=Input.get_joy_axis(p,JOY_AXIS_TRIGGER_RIGHT)>.3
			up=(su if throttle==0 else fire) or pull
			br=sd or Input.get_joy_axis(p,JOY_AXIS_TRIGGER_LEFT)>.3
			tb=Input.is_joy_button_pressed(p,JOY_BUTTON_X)
			g_up=Input.is_joy_button_pressed(p,JOY_BUTTON_RIGHT_SHOULDER)
			g_dn=Input.is_joy_button_pressed(p,JOY_BUTTON_LEFT_SHOULDER)
			if gearbox==1 and fire and throttle==0: # as in 1992: fire together with up or down changes gear
				if su: g_up=true
				if sd:
					g_dn=true
					br=false
	c.throttle=up and not br
	c.brake=br
	c.inp_steer=st
	c.turbo_on=tb and c.turbo>0 and c.throttle and c.fuel>0
	c.quick=RATE[sens]
	c.manual=gearbox==1
	if c.manual:
		if once("up",g_up): c.gear=mini(6,c.gear+1)
		if once("dn",g_dn): c.gear=maxi(1,c.gear-1)
# ---------- menus with a gamepad: turned into the matching keys ----------
static func menu_key(e:InputEvent)->int:
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: return KEY_UP
			JOY_BUTTON_DPAD_DOWN: return KEY_DOWN
			JOY_BUTTON_DPAD_LEFT: return KEY_LEFT
			JOY_BUTTON_DPAD_RIGHT: return KEY_RIGHT
			JOY_BUTTON_A: return KEY_ENTER
			JOY_BUTTON_B: return KEY_ESCAPE
			JOY_BUTTON_START: return KEY_P
	return 0
