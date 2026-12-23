class_name UI extends Control
## menus: keyboard, mouse and controller all work everywhere
var g; var page:="main"; var sel:=0; var stack:=[]; var rects:=[]; var xb:Font; var xm:Font; var cb:Font; var cm:Font; var rep:=0.0; var held:=""; var an:=0.0; var ca:=Color(0.1,0.7,1); var showing:=true; var res:=[]; var prog:=0.0; var loadt:=""; var loads:=""; var tip:=""; var lastm:=Vector2.ZERO; var edges:={}
const MODES=[["race","RACE THE COMPUTER","Grid start against up to seven rivals. Every lap opens onto a new destination."],["solo","SINGLE PLAYER TOUR","Just you, the car and the clock. A clean run through every destination."],["duo","TWO PLAYERS","Split-screen, head to head. Add computer rivals if you like."],["trial","TIME TRIAL","Chase your own ghost. Best laps are saved per destination and car."],["practice","PRACTICE","Unlimited laps with a racing-line guide. Change nothing, learn everything."]]
const WX=[["dry","DRY"],["overcast","OVERCAST"],["wet","WET"],["changeable","CHANGEABLE"]]; const TM=[["sunrise","SUNRISE",6.95],["day","DAY",13.0],["sunset","SUNSET",18.0],["night","NIGHT",23.0],["cycle","FULL DAY CYCLE",5.9]]; const DF=[["ROOKIE",0.80],["PRO",0.88],["ELITE",0.95],["LEGEND",1.0]]; const HL=["OFF","STANDARD","RELAXED"]; const AS=["OFF","SPORT","FULL"]; const QN=["PERFORMANCE","BALANCED","HIGH","ULTRA"]
func _init(): xb=load("res://assets/fonts/x800.woff2"); xm=load("res://assets/fonts/x700.woff2"); cb=load("res://assets/fonts/c700.woff2"); cm=load("res://assets/fonts/c500.woff2"); set_anchors_preset(PRESET_FULL_RECT); mouse_filter=MOUSE_FILTER_IGNORE
func go(p:String,push:=true): 
	if push: stack.append([page,sel])
	page=p; sel=0; an=0.0; g.on_page(p)
func back():
	if stack.is_empty(): return
	var s=stack.pop_back(); page=s[0]; sel=s[1]; an=0.0; g.snd.play("back"); g.on_page(page)
static func cyc(v:int,d:int,n:int)->int: return posmod(v+d,n)
static func idx(a:Array,k)->int:
	for i in a.size():
		if a[i][0]==k: return i
	return 0
func items()->Array:
	var s=g.set_; var c=g.cfg; var o=[]
	match page:
		"main":
			for m in MODES: o.append({"t":m[1],"tip":m[2],"go":func(): s.mode=m[0]; g.fix_setup(); go("setup")})
			o.append({"t":"OPTIONS","tip":"Graphics, sound and controls.","go":func(): go("options")}); o.append({"t":"CONTROLS","tip":"Every key and button.","go":func(): go("controls")}); if not OS.has_feature("web"): o.append({"t":"QUIT","tip":"","go":func(): g.quit()})
		"setup":
			var two=s.mode=="duo"
			o.append({"t":"PLAYER 1 CAR" if two else "CAR","v":func(): return D.C[D.CARS[s.car1]].name,"d":func(d): s.car1=cyc(s.car1,d,5); g.show_car(1),"go":func(): go("garage1")}); o.append({"t":"GEARBOX","v":func(): return "AUTOMATIC" if s.auto1 else "MANUAL","d":func(_d): s.auto1=not s.auto1,"tip":"Manual: E / Q on the keyboard, RB / LB or B / X on a controller, wheel with the mouse."})
			if two: o.append({"t":"PLAYER 2 CAR","v":func(): return D.C[D.CARS[s.car2]].name,"d":func(d): s.car2=cyc(s.car2,d,5); g.show_car(2),"go":func(): go("garage2")}); o.append({"t":"P2 GEARBOX","v":func(): return "AUTOMATIC" if s.auto2 else "MANUAL","d":func(_d): s.auto2=not s.auto2,"tip":"Player 2 manual: full stop / comma on the keyboard, RB / LB on a controller."})
			o.append({"t":"START AT" if g.touring() else "DESTINATION","v":func(): return D.W[D.WORLDS[s.dest]].title,"d":func(d): s.dest=cyc(s.dest,d,6); g.preview_world(),"tip":"The first lap's destination. Each lap after that is somewhere new." if g.touring() else "Lap this destination over and over."})
			if s.mode in ["trial","practice"]: o.append({"t":"FORMAT","v":func(): return "WORLD TOUR" if s.tour else "ONE DESTINATION","d":func(_d): s.tour=not s.tour,"tip":"World Tour moves to a new destination every lap. One Destination lets you hunt a single lap time against your ghost."})
			if s.mode!="practice" and s.mode!="trial": o.append({"t":"LAPS","v":func(): return "%d LAPS · %d DESTINATIONS"%[s.laps,mini(s.laps,6)],"d":func(d): s.laps=clampi(s.laps+d,1,12),"tip":"Every lap is 4 to 5 km, about a minute and three quarters."})
			o.append({"t":"WEATHER","v":func(): return WX[idx(WX,s.wx)][1],"d":func(d): s.wx=WX[cyc(idx(WX,s.wx),d,4)][0]; g.preview_sky(),"tip":"Changeable: clouds build, the rain arrives, puddles form and a line dries out again while you race."})
			o.append({"t":"TIME OF DAY","v":func(): return TM[idx(TM,s.time)][1],"d":func(d): s.time=TM[cyc(idx(TM,s.time),d,5)][0]; g.preview_sky(),"tip":"Full Day Cycle runs from dawn, through noon and dusk, into the night during the race."})
			if s.mode=="race" or two: o.append({"t":"RIVALS","v":func(): return str(s.rivals) if s.rivals>0 else "NONE","d":func(d): s.rivals=clampi(s.rivals+d,0 if two else 1,6 if two else 7)}); o.append({"t":"DIFFICULTY","v":func(): return DF[s.diff][0],"d":func(d): s.diff=clampi(s.diff+d,0,3)})
			o.append({"t":"DRIVING ASSISTS","v":func(): return AS[s.assist],"d":func(d): s.assist=clampi(s.assist+d,0,2),"tip":"Stability and traction control. Off lets the car slide and spin its wheels."}); o.append(_help()); o.append({"t":"RACING LINE","v":func(): return "ON" if s.guide else "OFF","d":func(_d): s.guide=not s.guide,"tip":"Green is flat out, yellow lift, red brake."})
			o.append({"t":"START  ›","big":true,"go":func(): g.start_race()}); o.append({"t":"BACK","go":func(): back()})
		"garage1","garage2":
			var n="1" if page=="garage1" else "2"
			o.append({"t":"CAR","v":func(): return D.C[D.CARS[s["car"+n]]].name,"d":func(d): s["car"+n]=cyc(s["car"+n],d,5); g.show_car(int(n))}); o.append({"t":"PAINT","v":func(): return D.PAINTS[s["paint"+n]][0].to_upper(),"d":func(d): s["paint"+n]=cyc(s["paint"+n],d,D.PAINTS.size()); g.show_car(int(n))}); o.append({"t":"SELECT  ›","big":true,"go":func(): back()})
		"options":
			o.append({"t":"GRAPHICS","v":func(): return QN[c.quality],"d":func(d): c.quality=clampi(c.quality+d,0,3); g.apply_cfg(true),"tip":"Balanced suits a MacBook Air. High and Ultra are for a cool, plugged-in Mac or a smaller window." if not OS.has_feature("web") else "Balanced suits a laptop. Use the lowest setting on a TV or an older computer."}); o.append({"t":"RESOLUTION","v":func(): return "AUTOMATIC" if c.dyn else "%d %%"%int(c.scale*100),"d":func(d): _scale(d),"tip":"Automatic adjusts 3D resolution on the fly to hold a smooth frame rate."}); o.append({"t":"DISPLAY","v":func(): return "FULL SCREEN" if c.full else "WINDOW","d":func(_d): c.full=not c.full; g.apply_cfg()}); o.append({"t":"MOTION BLUR","v":func(): return "ON" if c.blur else "OFF","d":func(_d): c.blur=not c.blur; g.apply_cfg()}); o.append({"t":"CAMERA SHAKE","v":func(): return "ON" if c.shake else "OFF","d":func(_d): c.shake=not c.shake})
			for x in [["MUSIC","vm"],["EFFECTS","vs"],["ENGINES","ve"]]: o.append({"t":x[0],"v":func(): return "%d"%roundi(c[x[1]]*10),"d":func(d): c[x[1]]=clampf(c[x[1]]+d*0.1,0,1); g.apply_cfg()})
			o.append({"t":"STEERING INPUT","v":func(): return "KEYBOARD" if c.input=="kb" else "MOUSE","d":func(_d): c.input="mouse" if c.input=="kb" else "kb","tip":"Mouse: move to steer, left button throttle, right button brake, wheel to shift. A controller always works too."}); o.append({"t":"SPEED UNITS","v":func(): return "KM/H" if c.kmh else "MPH","d":func(_d): c.kmh=not c.kmh}); o.append({"t":"FRAME COUNTER","v":func(): return "ON" if c.fps else "OFF","d":func(_d): c.fps=not c.fps}); o.append({"t":"BACK","go":func(): g.save(); back()})
		"controls": o.append({"t":"STEERING CHECK","v":func(): return _stick(),"tip":"Everything the game can see trying to steer. With your hands off it should say Straight Ahead; a few percent of stick is normal and is re-centred on every grid."}); o.append({"t":"BACK","go":func(): back()})
		"pause": o.append({"t":"RESUME","go":func(): g.pause(false)}); o.append({"t":"RESTART","go":func(): g.pause(false); g.start_race()}); o.append(_help()); o.append({"t":"OPTIONS","go":func(): go("options")}); o.append({"t":"CONTROLS","go":func(): go("controls")}); o.append({"t":"LEAVE RACE","go":func(): g.pause(false); g.to_menu()})
		"results": o.append({"t":"RACE AGAIN","go":func(): g.start_race()}); o.append({"t":"CHANGE SETUP","go":func(): g.to_menu(true)}); o.append({"t":"MAIN MENU","go":func(): g.to_menu()})
	return o
func _stick()->String:
	var a=[]
	if Inp.k([KEY_A,KEY_LEFT]): a.append("LEFT KEY")
	if Inp.k([KEY_D,KEY_RIGHT]): a.append("RIGHT KEY")
	for p in Input.get_connected_joypads():
		var x=Input.get_joy_axis(p,JOY_AXIS_LEFT_X)
		if absf(x)>=0.02: a.append(("STICK LEFT %d %%" if x<0 else "STICK RIGHT %d %%")%int(absf(x)*100))
		if Input.is_joy_button_pressed(p,JOY_BUTTON_DPAD_LEFT): a.append("D-PAD LEFT")
		if Input.is_joy_button_pressed(p,JOY_BUTTON_DPAD_RIGHT): a.append("D-PAD RIGHT")
	if g.cfg.input=="mouse": a.append("MOUSE %+d %%"%int((get_viewport().get_mouse_position().x/get_viewport().get_visible_rect().size.x-0.5)*200))
	return "  ·  ".join(a) if a.size()>0 else "STRAIGHT AHEAD"
func _help()->Dictionary: return {"t":"CORNERING HELP","v":func(): return HL[g.set_.help],"d":func(d): g.set_help(d),"tip":["Off: the raw car. Brake in a straight line, turn, then power out.","Standard: brakes and power leave grip for steering, with a lighter safety net.","Relaxed: more grip in corners, and lifting or braking always slows you enough to make the turn."][g.set_.help]}
func _scale(d:int):
	var c=g.cfg
	if c.dyn: c.dyn=false; c.scale=1.0 if d<0 else 0.5
	else:
		c.scale=snappedf(c.scale+d*0.1,0.1)
		if c.scale>1.01 or c.scale<0.49: c.dyn=true; c.scale=0.7
	g.apply_cfg()
func act(a:String):
	var it=items(); if it.is_empty(): return
	match a:
		"up": sel=cyc(sel,-1,it.size()); g.snd.play("ui",0.5)
		"down": sel=cyc(sel,1,it.size()); g.snd.play("ui",0.5)
		"left","right": if it[sel].has("d"): it[sel].d.call(-1 if a=="left" else 1); g.snd.play("ui",0.7,1.2)
		"ok":
			if it[sel].has("go"): g.snd.play("ok",0.7); it[sel].go.call()
			elif it[sel].has("d"): it[sel].d.call(1); g.snd.play("ui",0.7,1.2)
		"back":
			if page=="pause": g.pause(false)
			elif page=="options": g.save(); back()
			elif page!="results": back()
func _input(ev):
	if not showing or page=="loading": return
	if ev is InputEventMouseMotion:
		for i in rects.size(): if rects[i].has_point(ev.position) and i!=sel: sel=i
	elif ev is InputEventMouseButton and ev.pressed:
		for i in rects.size():
			if rects[i].has_point(ev.position):
				sel=i; if ev.button_index==MOUSE_BUTTON_LEFT: act("left" if items()[i].has("d") and ev.position.x<rects[i].position.x+rects[i].size.x*0.56 and items()[i].has("v") and ev.position.x>rects[i].position.x+rects[i].size.x*0.40 else ("ok" if not items()[i].has("v") else "right"))
				return
func _process(dt):
	an=minf(1.0,an+dt*3.5); queue_redraw(); if not showing or page=="loading": return
	var a=""; var K=[["up",[KEY_UP,KEY_W]],["down",[KEY_DOWN,KEY_S]],["left",[KEY_LEFT,KEY_A]],["right",[KEY_RIGHT,KEY_D]],["ok",[KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]],["back",[KEY_ESCAPE,KEY_BACKSPACE]]]
	for x in K: if Inp.k(x[1]): a=x[0]
	for p in Input.get_connected_joypads():
		var X=Input.get_joy_axis(p,0); var Y=Input.get_joy_axis(p,1)
		if Input.is_joy_button_pressed(p,JOY_BUTTON_DPAD_UP) or Y<-0.6: a="up"
		elif Input.is_joy_button_pressed(p,JOY_BUTTON_DPAD_DOWN) or Y>0.6: a="down"
		elif Input.is_joy_button_pressed(p,JOY_BUTTON_DPAD_LEFT) or X<-0.6: a="left"
		elif Input.is_joy_button_pressed(p,JOY_BUTTON_DPAD_RIGHT) or X>0.6: a="right"
		elif Input.is_joy_button_pressed(p,JOY_BUTTON_A): a="ok"
		elif Input.is_joy_button_pressed(p,JOY_BUTTON_B) or (page=="pause" and Input.is_joy_button_pressed(p,JOY_BUTTON_START)): a="back"
	if a!=held: held=a; rep=0.38; if a!="": act(a)
	elif a!="" and a not in ["ok","back"]: rep-=dt; if rep<0: rep=0.11; act(a)
func txt(p:Vector2,s:String,f:Font,z:int,c:Color,al:=0): var w=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,z).x; draw_string(f,p-Vector2(w*0.5*al,0),s,HORIZONTAL_ALIGNMENT_LEFT,-1,z,c)
func _draw():
	if not showing: rects=[]; return
	var S=size; var W=Color.WHITE; var e=1.0-pow(1.0-an,3.0); ca=ca.lerp(D.W[D.WORLDS[g.set_.dest]].ca,0.08)
	if page=="loading":
		draw_rect(Rect2(Vector2.ZERO,S),Color(0.010,0.012,0.018)); draw_rect(Rect2(0,S.y*0.62,S.x*prog,3),ca); txt(Vector2(90,S.y*0.58),loadt,xb,150,W); txt(Vector2(96,S.y*0.62+50),loads,cb,30,Color(1,1,1,0.6)); txt(Vector2(S.x-90,S.y*0.62+50),"%d %%"%int(prog*100),cb,30,Color(1,1,1,0.6),2); txt(Vector2(96,S.y-60),tip,cm,24,Color(1,1,1,0.45)); return
	# left-hand glass
	var g0=Color(0.008,0.010,0.016,0.88); var g1=Color(g0,0.62); var g2=Color(g0,0.0); var w1=S.x*0.30; var w2=S.x*0.66
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(w1,0),Vector2(w1,S.y),Vector2(0,S.y)]),PackedColorArray([g0,g1,g1,g0])); draw_polygon(PackedVector2Array([Vector2(w1,0),Vector2(w2,0),Vector2(w2,S.y),Vector2(w1,S.y)]),PackedColorArray([g1,g2,g2,g1]))
	if page=="pause" or page=="results": draw_rect(Rect2(Vector2.ZERO,S),Color(0.0,0.0,0.01,0.45))
	var x=90.0-30.0*(1.0-e); var y=92.0
	if page=="main": txt(Vector2(x,y+96),"APEX",xb,176,W); txt(Vector2(x+4,y+142),"WORLD TOUR",cb,40,ca.lerp(W,0.25)); y+=196
	else: txt(Vector2(x,y+56),{"setup":MODES[idx(MODES,g.set_.mode)][1],"garage1":"GARAGE","garage2":"GARAGE · PLAYER 2","options":"OPTIONS","controls":"CONTROLS","pause":"PAUSED","results":"RESULTS"}[page],xb,88,W); draw_rect(Rect2(x+2,y+74,90,5),ca); y+=112
	if page=="controls": _controls(x,y); y=S.y-130
	if page=="results": y=_results(x,y)+26
	var it=items(); sel=clampi(sel,0,maxi(it.size()-1,0)); rects=[]; var H=44.0 if it.size()>13 else 48.0 if it.size()>11 else (54.0 if page!="main" else 60.0); var wid=640.0
	for i in it.size():
		var q=it[i]; var on=i==sel; var r=Rect2(x-16,y,wid,H-6); rects.append(r); if q.get("big",false) and not on: draw_rect(Rect2(r.position,Vector2(260,r.size.y)),Color(ca,0.22))
		if on: draw_rect(Rect2(r.position,Vector2(r.size.x if q.has("v") else 420.0,r.size.y)),Color(ca,0.92 if q.get("big",false) else 0.20)); draw_rect(Rect2(r.position,Vector2(5,r.size.y)),ca)
		var fz=36 if page=="main" else 29; txt(Vector2(x+6,y+H*0.5+fz*0.27),q.t,xm if page=="main" else cb,fz if page!="main" else 42,W if on else Color(1,1,1,0.66))
		if q.has("v"): var cx=x+wid*0.70; txt(Vector2(cx,y+H*0.5+8),q.v.call(),cb,28,W if on else Color(1,1,1,0.85),1); if on: txt(Vector2(x+wid*0.44,y+H*0.5+8),"‹",cb,34,ca.lerp(W,0.4),1); txt(Vector2(x+wid*0.945,y+H*0.5+8),"›",cb,34,ca.lerp(W,0.4),1)
		y+=H
	if it.size()>0 and it[sel].get("tip","")!="": draw_multiline_string(cm,Vector2(x+4,minf(y+34,S.y-64)),it[sel].tip,HORIZONTAL_ALIGNMENT_LEFT,640,24,3,Color(1,1,1,0.6))
	if page=="setup" or page.begins_with("garage"): _carcard(S,2 if page=="garage2" or (page=="setup" and g.shown==2) else 1)
	if page=="main": txt(Vector2(S.x-60,S.y-44),"ARROWS / STICK  MOVE      ENTER / A  SELECT      ESC / B  BACK",cm,20,Color(1,1,1,0.45),2)
func _carcard(S:Vector2,p:int):
	var c=D.C[D.CARS[g.set_["car%d"%p]]]; var x=S.x-60; var y=S.y-268; txt(Vector2(x,y),c.make,cb,30,ca.lerp(Color.WHITE,0.3),2); txt(Vector2(x,y+84),c.name,xb,104,Color.WHITE,2); txt(Vector2(x,y+118),c.spec,cm,23,Color(1,1,1,0.7),2); var L=["TOP SPEED","ACCELERATION","HANDLING","BRAKING"]
	for i in 4: var bx=x-620+i*160; txt(Vector2(bx,y+158),L[i],cb,17,Color(1,1,1,0.55)); draw_rect(Rect2(bx,y+168,140,6),Color(1,1,1,0.15)); draw_rect(Rect2(bx,y+168,140*c.stats[i],6),ca)
func _controls(x:float,y:float):
	var R=[["","KEYBOARD · P1","PLAYER 2 KEYS","CONTROLLER"],["Throttle / brake","W / S  (or arrows)","Up / Down","RT / LT  (R2 / L2)"],["Steer","A / D  (or arrows)","Left / Right","Left stick"],["Shift up / down","E / Q","full stop / comma","RB / LB  or  B / X"],["Handbrake","Space","Enter","A  (Cross)"],["Change camera","C","/","Y  (Triangle)"],["Look back","B","L","Press right stick"],["Back to track","R","Backspace","View / Share"],["Pause","Esc","Esc","Menu / Options"],["","","",""],["Mouse steering","move to steer · left throttle · right brake · wheel shifts · turn on in Options","",""],["Two players","two controllers, or controller + keyboard, or WASD + arrows on one keyboard","",""],["Reversing","automatic: hold brake at a standstill · manual: shift down from first","",""]]
	draw_rect(Rect2(x-24,y-10,1260,R.size()*46+20),Color(0,0,0,0.45))
	for i in R.size():
		for j in 4: txt(Vector2(x+[0,270,600,880][j],y+34+i*46),R[i][j],cb if j==0 or i==0 else cm,25,ca.lerp(Color.WHITE,0.35) if i==0 else Color(1,1,1,0.95 if j==0 else 0.75))
func _results(x:float,y:float)->float:
	draw_rect(Rect2(x-24,y-6,1180,res.size()*46+16),Color(0,0,0,0.45))
	for r in res:
		for j in r.size()-1: txt(Vector2(x+[0,70,330,620,850,1010][j],y+32),str(r[j]),xb if j==0 else cb,30,ca.lerp(Color.WHITE,0.35) if r[-1]==1 else (Color(1,1,1,0.5) if r[-1]==2 else Color(1,1,1,0.88))) 
		y+=46
	return y+16
