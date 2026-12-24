class_name Hud extends Control
## race overlay, drawn as vectors so it stays razor sharp on Retina
var v:View; var g; var xb:Font; var xm:Font; var cb:Font; var cm:Font; var map:=PackedVector2Array(); var mapw:=""; var msg:=""; var mt:=0.0; var sub:=""; var card:=0.0; var ct:=""; var cs:=""; var ca:=Color(0.1,0.7,1); var big:=""; var bigt:=0.0; var rp:=0.0; var delta:=NAN; var mscale:=1.0; var moff:=Vector2.ZERO; var lastlap:=""; var llt:=0.0
func _init(): xb=load("res://assets/fonts/x800.woff2"); xm=load("res://assets/fonts/x700.woff2"); cb=load("res://assets/fonts/c700.woff2"); cm=load("res://assets/fonts/c500.woff2"); mouse_filter=MOUSE_FILTER_IGNORE; set_anchors_preset(PRESET_FULL_RECT)
static func ft(t:float)->String: return "--:--.---" if t<=0 or is_nan(t) else "%d:%02d.%03d"%[int(roundf(t*1000))/60000,(int(roundf(t*1000))/1000)%60,int(roundf(t*1000))%1000]
func say(a:String,b:="",t:=2.2): msg=a; sub=b; mt=t
func title(w:RaceWorld): ct=w.cfg.title; cs=w.cfg.sub; card=5.0; ca=w.cfg.ca
func txt(p:Vector2,s:String,f:Font,z:int,c:Color,al:=0): # al 0 left, 1 centre, 2 right
	var w=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,z).x; var q=p-Vector2(w*0.5*al,0); draw_string(f,q+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,z,Color(0,0,0,0.55*c.a)); draw_string(f,q,s,HORIZONTAL_ALIGNMENT_LEFT,-1,z,c)
func panel(r:Rect2,a:=0.42): var s=StyleBoxFlat.new(); s.bg_color=Color(0.02,0.025,0.035,a); s.set_corner_radius_all(6); s.skew=Vector2(0.10,0); draw_style_box(s,r)
func _process(dt): mt=maxf(0,mt-dt); card=maxf(0,card-dt); bigt=maxf(0,bigt-dt); llt=maxf(0,llt-dt); queue_redraw()
func _draw():
	if not v or not v.car or not g: return
	var c:RCar=v.car; var S=size; var k=clampf(S.y/1000.0,0.62,1.0); var W=Color.WHITE; var D2=Color(1,1,1,0.62); var split=S.y<700; ca=c.world.cfg.ca
	if v.intro>0.0 and g.state=="grid":
		pass
	if c.finished: _card(S,k); return
	rp=lerpf(rp,c.rpm/c.red,0.45)
	# --- instrument cluster
	var R=132.0*k; var o=Vector2(S.x-R-44*k,S.y-R*0.86-30*k); var a0=deg_to_rad(140); var a1=deg_to_rad(400)
	draw_circle(o,R*1.06,Color(0.01,0.013,0.02,0.45)); draw_arc(o,R*0.94,a0,a1,72,Color(1,1,1,0.13),9*k,true); var rl=lerpf(a0,a1,0.88); draw_arc(o,R*0.94,rl,a1,16,Color(1,0.12,0.10,0.55),9*k,true)
	var e=lerpf(a0,a1,clampf(rp,0.02,1.0)); var hot=rp>0.88; var fc=(Color(1,0.16,0.10) if hot else ca.lerp(W,0.25)); draw_arc(o,R*0.94,a0,e,72,fc,9*k,true); draw_line(o+Vector2.from_angle(e)*R*0.70,o+Vector2.from_angle(e)*R*1.0,W,3.5*k,true)
	var nr=int(c.red/1000.0)+1
	for i in nr+1:
		var x=float(i)*1000.0/c.red; if x>1.02: continue
		var an=lerpf(a0,a1,x); draw_line(o+Vector2.from_angle(an)*R*0.83,o+Vector2.from_angle(an)*R*0.89,Color(1,1,1,0.75),2*k,true); var q=o+Vector2.from_angle(an)*R*0.71; txt(q+Vector2(0,6*k),str(i),xm,int(19*k),Color(1,1,1,0.7),1)
	var sp=c.speed*(3.6 if g.cfg.kmh else 2.23694); txt(o+Vector2(0,24*k),str(int(sp)),xb,int(86*k),W,1); txt(o+Vector2(0,50*k),"KM/H" if g.cfg.kmh else "MPH",cb,int(17*k),D2,1); var gs="R" if c.gear<0 else ("N" if c.locked else str(c.gear)); txt(o+Vector2(0,104*k),gs,xb,int(58*k),(Color(1,0.3,0.2) if hot else ca.lerp(W,0.35)),1); txt(o+Vector2(42*k,100*k),"AUTO" if c.auto else "MANUAL",cb,int(13*k),D2,0)
	if hot and not c.auto and int(v.t*12)%2==0: draw_arc(o,R*1.10,0,TAU,64,Color(1,0.15,0.1,0.8),5*k,true)
	# pedals
	for i in 2: var h=70.0*k; var q=o+Vector2(-R*1.22-(1-i)*14*k,R*0.30); var val=c.thr if i==1 else c.brk; draw_rect(Rect2(q-Vector2(0,h),Vector2(8*k,h)),Color(1,1,1,0.12)); draw_rect(Rect2(q-Vector2(0,h*val),Vector2(8*k,h*val)),Color(0.2,1,0.45) if i==1 else Color(1,0.2,0.15))
	if c.saving>0.12: txt(o+Vector2(-R*1.22-10*k,R*0.30+24*k),"HELP",cb,int(15*k),Color(1,0.75,0.2,clampf(c.saving*2.0,0,1)),1)
	_corner(c,S,k,W)
	# --- position / lap
	var x0=44*k; var y0=40*k
	if g.show_pos: txt(Vector2(x0,y0+76*k),str(g.pos_of(c)),xb,int(104*k),W,0); var w1=xb.get_string_size(str(g.pos_of(c)),HORIZONTAL_ALIGNMENT_LEFT,-1,int(104*k)).x; txt(Vector2(x0+w1+8*k,y0+76*k),"/%d"%g.cars.size(),xm,int(44*k),D2,0); x0+=w1+92*k; draw_line(Vector2(x0-22*k,y0+4*k),Vector2(x0-22*k,y0+78*k),Color(1,1,1,0.3),2)
	txt(Vector2(x0,y0+18*k),"LAP" if g.laps<900 else "FREE DRIVE",cb,int(19*k),D2,0); txt(Vector2(x0,y0+70*k),"%d/%d"%[c.lap+1,g.laps] if g.laps<900 else str(c.lap+1),xb,int(56*k),W,0)
	# --- times
	var tx=S.x-44*k; txt(Vector2(tx,y0+18*k),"LAP TIME",cb,int(17*k),D2,2); txt(Vector2(tx,y0+66*k),ft(maxf(c.lap_time,0.001)),xb,int(54*k),W if c.valid else Color(1,0.5,0.4),2); var bt=g.best_for(c); txt(Vector2(tx,y0+94*k),"BEST  "+ft(bt),cb,int(20*k),D2,2)
	if not is_nan(delta): txt(Vector2(tx,y0+126*k),"%+.2f"%delta,xb,int(34*k),Color(0.25,1,0.5) if delta<0 else Color(1,0.35,0.28),2)
	# --- standings
	if g.show_pos and not split:
		var y=y0+150*k; var ord=g.order()
		for i in mini(ord.size(),8):
			var r:RCar=ord[i]; var me=r==c; panel(Rect2(44*k,y,248*k,27*k),0.62 if me else 0.34); if me: draw_rect(Rect2(41*k,y,4*k,27*k),ca)
			txt(Vector2(58*k,y+20*k),str(i+1),cb,int(18*k),W if me else D2,0); txt(Vector2(84*k,y+20*k),r.name,cb,int(18*k),W if me else Color(1,1,1,0.85),0); var gp=(ord[0].total-r.total)/maxf(r.speed,18.0) if g.state!="grid" else 0.0; txt(Vector2(282*k,y+20*k),"LEADER" if i==0 else "+%.1f"%gp,cm,int(17*k),D2,2); y+=30*k
	_map(Vector2(44*k,S.y-44*k),(118 if split else 200)*k,c)
	# conditions
	var hr=g.atmos.hour; var cond="%02d:%02d   %s"%[int(hr),int(fmod(hr,1.0)*60),("HEAVY RAIN" if g.atmos.rain>0.5 else ("RAIN" if g.atmos.rain>0.08 else ("DAMP TRACK" if g.atmos.wet>0.25 else ("OVERCAST" if g.atmos.cover>0.7 else "DRY"))))]; txt(Vector2(S.x*0.5,y0+16*k),cond,cb,int(19*k),D2,1)
	if g.laps>1 and g.laps<900 and c.lap+1<g.laps and c.world.length-c.lapdist<900 and c.lapdist>0: var nx=g.world_for(c.lap+1); var dd=c.world.length-c.lapdist; txt(Vector2(S.x*0.5,y0+46*k),("WORLD GATE  %d m   ›   %s"%[int(dd),nx.cfg.title]) if nx!=c.world else ("NEXT LAP  %d m"%int(dd)),cb,int(24*k),nx.cfg.ca.lerp(W,0.45),1)
	if c.wrong>1.0: txt(Vector2(S.x*0.5,S.y*0.30),"WRONG WAY",xb,int(70*k),Color(1,0.25,0.2),1)
	if mt>0: var a=clampf(mt*2,0,1); txt(Vector2(S.x*0.5,S.y*0.27),msg,xb,int(60*k),Color(1,1,1,a),1); txt(Vector2(S.x*0.5,S.y*0.27+34*k),sub,cb,int(25*k),Color(ca.lerp(W,0.4),a),1)
	if bigt>0: var a=clampf(bigt*2.2,0,1); var z=1.0+0.35*clampf(1-bigt,0,1); txt(Vector2(S.x*0.5,S.y*0.42+60*k),big,xb,int(230*k*z),Color(ca.lerp(W,0.6),a),1)
	_card(S,k)
## corner board: which way, how tight, and red when you are carrying too much speed for it
var _ca:=0.0; var _cd:=0.0; var _ct:=0; var _co:=0.0
## the next bend: x = direction (+1 right, -1 left, 0 none), y = how tight, z = metres ahead. World.kl is positive for LEFT bends.
static func bend(c:RCar)->Vector3:
	var w=c.world; var n=w.n; var reach=minf(40.0+c.speed*3.2,260.0); var best=0.0; var at_=0.0
	for q in range(int(6.0/w.step),int(reach/w.step),4):
		var kk=w.kl[(c.idx+q)%n]
		if absf(kk)>0.0045:
			if absf(kk)>absf(best): best=kk; at_=q*w.step
			elif absf(best)>0.0 and absf(kk)<absf(best)*0.8: break
		elif best!=0.0: break
	return Vector3(-signf(best),absf(best),at_)
func _corner(c:RCar,S:Vector2,k:float,W:Color):
	if c.help<=0.0 or c.guard.size()!=c.world.n: return
	var w=c.world; var n=w.n; var bd=bend(c); var best=bd.y; var at_=bd.z
	_ca=move_toward(_ca,1.0 if best!=0.0 else 0.0,get_process_delta_time()*5.0)
	if best!=0.0: _cd=bd.x; _ct=1+int(absf(best)>0.0075)+int(absf(best)>0.0115); var gi=(c.idx+int(at_/w.step))%n; var vs=lerpf(c.guard[gi],c.guardw[gi],clampf(c.wet*1.15,0,1)); var need=sqrt(vs*vs+2.0*9.0*maxf(at_-8.0,0.0)); _co=lerpf(_co,clampf((c.speed/maxf(need,1.0)-0.92)/0.12,0,1),0.2)
	if _ca<=0.02: return
	var col=ca.lerp(W,0.55).lerp(Color(1,0.18,0.10),_co); col.a=_ca*0.95; var p=Vector2(S.x*0.5,S.y*0.165)
	for i in _ct: var x=p.x+(i-(_ct-1)*0.5)*34.0*k*_cd; draw_polyline([Vector2(x-9*k*_cd,p.y-20*k),Vector2(x+9*k*_cd,p.y),Vector2(x-9*k*_cd,p.y+20*k)],Color(0,0,0,0.45*_ca),13*k,true); draw_polyline([Vector2(x-9*k*_cd,p.y-20*k),Vector2(x+9*k*_cd,p.y),Vector2(x-9*k*_cd,p.y+20*k)],col,8*k,true)
	if _co>0.6: txt(Vector2(p.x,p.y+52*k),"BRAKE",xb,int(30*k),col,1)
func _card(S:Vector2,k:float):
	if card<=0: return
	var a=clampf(card*1.3,0,1)*clampf((5.0-card)*3.0,0,1); var y=S.y*0.70; var sl=(1.0-clampf((5.0-card)*2.5,0,1))*80.0; var x=S.x*0.5-sl; var w=xb.get_string_size(ct,HORIZONTAL_ALIGNMENT_LEFT,-1,int(112*k)).x; draw_rect(Rect2(x-w*0.5,y+16*k,w*clampf((5.0-card)*1.4,0,1),4*k),Color(ca,a)); txt(Vector2(x,y),ct,xb,int(112*k),Color(1,1,1,a),1); txt(Vector2(x,y+48*k),cs,cb,int(27*k),Color(1,1,1,a*0.85),1)
func _map(bl:Vector2,sz:float,c:RCar):
	var w=c.world
	if mapw!=w.id:
		mapw=w.id; map=PackedVector2Array(); var mn=Vector2(1e9,1e9); var mx=-mn
		for i in range(0,w.n,6): var p=Vector2(w.P[i].x,w.P[i].z); map.append(p); mn=mn.min(p); mx=mx.max(p)
		map.append(map[0]); mscale=1.0/maxf(mx.x-mn.x,mx.y-mn.y); moff=(mn+mx)*0.5
	var o=bl+Vector2(sz*0.5,-sz*0.5); var q=PackedVector2Array(); for p in map: q.append(o+(p-moff)*mscale*sz)
	draw_polyline(q,Color(0,0,0,0.5),9,true); draw_polyline(q,Color(1,1,1,0.85),3.2,true); var s0=o+(Vector2(w.P[0].x,w.P[0].z)-moff)*mscale*sz; draw_circle(s0,4,Color(1,0.85,0.2))
	for r in g.cars: if r.world==w and r!=c: draw_circle(o+(Vector2(r.pos.x,r.pos.z)-moff)*mscale*sz,5,Color(1,0.35,0.25) if r.human<0 else Color(0.3,1,0.5))
	var me=o+(Vector2(c.pos.x,c.pos.z)-moff)*mscale*sz; var f=Vector2(c.fwd.x,c.fwd.z); var n=Vector2(-f.y,f.x); draw_colored_polygon(PackedVector2Array([me+f*11,me-f*7+n*7,me-f*3,me-f*7-n*7]),w.cfg.ca.lerp(Color.WHITE,0.2))
