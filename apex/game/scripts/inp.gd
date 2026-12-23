class_name Inp extends RefCounted
## one driver's controls. device: "kb1" WASD, "kb2" arrows, "kb" both, "mouse", or a joypad id
var dev; var st:=0.0; var th:=0.0; var br:=0.0; var prev:={}; var o:={"thr":0.0,"brk":0.0,"steer":0.0,"hand":0.0,"up":false,"down":false,"cam":false,"look":false,"reset":false}
func _init(d): dev=d
static func k(a:Array)->bool:
	for x in a: if Input.is_physical_key_pressed(x): return true
	return false
func edge(n:String,v:bool)->bool: var r=v and not prev.get(n,false); prev[n]=v; return r
var wheel:=0
## stick centring. A worn or badly centred stick rests a little to one side and the car then pulls that way all race.
## While the cars wait on the grid, wherever the stick sits still near the middle is taken as straight ahead.
var cx:=0.0; var cl:=0.0; var ch:=0.0
func centre(x:float,dt:float):
	if absf(x-cl)>0.02 or absf(x)>0.30: cl=x; ch=0.0
	else:
		ch+=dt
		if ch>0.4: cx=lerpf(cx,x,0.2)
func stick(x:float)->float: x=(x-cx)/(1.0+absf(cx) if x*cx<0.0 else 1.0-absf(cx)); return signf(x)*pow(clampf((absf(x)-0.10)/0.86,0,1),1.5)
## Exactly one thing steers at a time: whatever was touched last ("keys", "stick", "dpad" or "mouse"). Never add them up:
## a pointer left at the side of the screen, or a key the system thinks is still down, would hold the wheels over for good.
var own:=""; var act:=-1; var force:=-1; var _kd:=1.0; var _dp:=1; var _sx:=0.0; var _mp:=Vector2.INF; var _mm:=0.0; var _pt:=99.0
func _pad(pads:Array)->int:
	if force>=0: return force
	if dev is int: return dev
	if dev!="kb" and dev!="mouse" or pads.is_empty(): return -1
	for p in pads: # the controller in use, not merely the first one listed
		if p!=act and (absf(Input.get_joy_axis(p,JOY_AXIS_LEFT_X))>0.6 or Input.get_joy_axis(p,JOY_AXIS_TRIGGER_RIGHT)>0.5) and (act<0 or not act in pads or absf(Input.get_joy_axis(act,JOY_AXIS_LEFT_X))<0.3 and Input.get_joy_axis(act,JOY_AXIS_TRIGGER_RIGHT)<0.2): act=p; break
	if not act in pads: act=pads[0]
	return act
func _owner(dt:float,kd:float,x:float,dp:int,pad:bool,mouse:bool,mp:Vector2)->void:
	_pt+=dt; _mm=maxf(0.0,_mm-dt*200.0)
	if own=="": own="stick" if pad else ("mouse" if mouse else "keys")
	if mouse:
		if _mp!=Vector2.INF: _mm+=_mp.distance_to(mp)
		_mp=mp
		if own!="mouse" and _mm>(160.0 if _pt<3.0 else 30.0): own="mouse"
	if kd!=_kd: 
		if kd!=0.0: own="keys"; _mm=0.0
		_kd=kd
	if pad:
		if absf(x-_sx)>0.06: 
			_sx=x
			if absf(x-cx)>0.16: own="stick"; _pt=0.0; _mm=0.0
		if dp!=_dp:
			if dp!=0: own="dpad"; _pt=0.0; _mm=0.0
			_dp=dp
	elif own in ["stick","dpad"]: own="mouse" if mouse else "keys"
func poll(dt:float,speed:float,grid:=false)->Dictionary:
	var pads=Input.get_connected_joypads(); var l=false; var r=false; var u=false; var d=false; var js=0.0; var jt=0.0; var jb=0.0; var hb=false; var up=false; var dn=false; var cam=false; var look=false; var rst=false; var pad=-1
	pad=_pad(pads); var ax_=0.0; var dp=0
	if not dev is int:
		var one=dev!="kb2"; var two=dev!="kb1"
		l=(one and k([KEY_A])) or (two and k([KEY_LEFT])); r=(one and k([KEY_D])) or (two and k([KEY_RIGHT])); u=(one and k([KEY_W])) or (two and k([KEY_UP])); d=(one and k([KEY_S])) or (two and k([KEY_DOWN]))
		if one: hb=k([KEY_SPACE]); up=k([KEY_E]); dn=k([KEY_Q]); cam=k([KEY_C]); look=k([KEY_B]); rst=k([KEY_R])
		if dev=="kb2": hb=k([KEY_CTRL]) and false or k([KEY_ENTER,KEY_KP_0]); up=k([KEY_PERIOD]); dn=k([KEY_COMMA]); cam=k([KEY_SLASH]); look=k([KEY_L]); rst=k([KEY_BACKSPACE])
		if dev=="kb": up=up or k([KEY_PERIOD]); dn=dn or k([KEY_COMMA])
	if pad>=0:
		var x=Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
		if grid: centre(x,dt)
		js=stick(x); jt=clampf(Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)*1.05,0,1); jb=clampf(Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)*1.05,0,1)
		ax_=x; dp=int(Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_RIGHT))-int(Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_LEFT))
		hb=hb or Input.is_joy_button_pressed(pad,JOY_BUTTON_A); up=up or Input.is_joy_button_pressed(pad,JOY_BUTTON_RIGHT_SHOULDER) or Input.is_joy_button_pressed(pad,JOY_BUTTON_B); dn=dn or Input.is_joy_button_pressed(pad,JOY_BUTTON_LEFT_SHOULDER) or Input.is_joy_button_pressed(pad,JOY_BUTTON_X); cam=cam or Input.is_joy_button_pressed(pad,JOY_BUTTON_Y); look=look or Input.is_joy_button_pressed(pad,JOY_BUTTON_RIGHT_STICK) or Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y)>0.7; rst=rst or Input.is_joy_button_pressed(pad,JOY_BUTTON_BACK)
	# keyboard steering is ramped: gentle at speed, quick to centre
	var tgt=float(r)-float(l); var ptr=Engine.get_main_loop().root.get_mouse_position() if dev=="mouse" else Vector2.ZERO; _owner(dt,tgt,ax_,dp,pad>=0,dev=="mouse",ptr); if own!="keys": tgt=0.0
	var rate=lerpf(4.2,1.9,clampf(speed/60.0,0,1)); if tgt==0.0 or tgt*st<0.0: rate=6.5
	st=move_toward(st,tgt,rate*dt); th=move_toward(th,float(u),dt*(6.0 if u else 9.0)); br=move_toward(br,float(d),dt*(6.0 if d else 10.0)); var s=st
	if dev=="mouse":
		var vp=Engine.get_main_loop().root; var w=vp.get_visible_rect().size.x; var m=(vp.get_mouse_position().x/w-0.5)*2.0; var ms=signf(m)*pow(clampf((absf(m)-0.035)/0.55,0,1),1.35); if own=="mouse": s=ms
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): th=1.0
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): br=1.0
	if wheel>0: up=true; prev["up"]=false
	elif wheel<0: dn=true; prev["dn"]=false
	wheel=0
	o.steer=clampf(js if own=="stick" else (dp*0.8 if own=="dpad" else s),-1,1); o.thr=maxf(th,jt); o.brk=maxf(br,jb); o.hand=1.0 if hb else 0.0; o.up=edge("up",up); o.down=edge("dn",dn); o.cam=edge("cam",cam); o.look=look; o.reset=edge("rst",rst); return o
func rumble(a:float,b:float,t:float):
	var p=_pad(Input.get_connected_joypads()); if p>=0: Input.start_joy_vibration(p,a,b,t)
func label()->String:
	if dev is int: return "CONTROLLER %d"%(dev+1)
	return {"kb1":"KEYBOARD · WASD","kb2":"KEYBOARD · ARROWS","kb":"KEYBOARD","mouse":"KEYBOARD + MOUSE"}[dev]
