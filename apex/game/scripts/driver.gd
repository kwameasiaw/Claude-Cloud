class_name Driver extends RefCounted
## AI driver: follows the baked racing line on the same physics as the player
var car:RCar; var skill:=0.95; var off:=0.0; var off_t:=0.0; var prof:={}; var seed_:=0.0; var stuck:=0.0; var rev:=0.0; var err:=0.0
func _init(c:RCar,sk:float): car=c; skill=sk; c.ai=self; c.auto=true; c.assist=1.0; seed_=randf()*100.0
static var cache:={}
const PACE:={"jesko":1.0,"huracan":1.107,"porsche":1.112,"f80":1.005,"chiron":1.054} # measured lap-time ratio
## evens the field: a rival is tuned to the pace of the player's car, whichever car that is
func balance(player:String): var r=PACE[car.key]/PACE[player]; car.grip*=pow(r,2.1); tune=pow(r,3.2)
var tune:=1.0
static func profile(w:RaceWorld,c:RCar,mu:float)->PackedFloat32Array:
	var k="%s|%s|%.2f|%.3f"%[w.id,c.key,mu,c.grip]; if cache.has(k): return cache[k]
	var n=w.n; var v=PackedFloat32Array(); v.resize(n); var g=c.grip*mu; var ae=0.6*c.sp.cla/c.m
	for i in n:
		var kk=absf(w.kl[i]); var lat=g*9.81*(1.0+0.9*absf(w.bank[i])); var den=kk-g*ae; v[i]=minf(c.vtop*1.05,sqrt(lat/den) if den>0.0006 else 200.0)
	for pass_ in 2:
		for i in range(n-1,-1,-1): var j=(i+1)%n; var u=v[j]; var al=clampf(u*u*absf(w.kl[j])/(g*9.81+g*ae*u*u),0,1); var dec=(g*(9.81+ae*u*u)*sqrt(1.0-al*al*0.85)*0.90+9.81*w.gr[j]+0.6*c.cda/c.m*u*u); v[i]=minf(v[i],sqrt(u*u+2.0*dec*w.step))
	cache[k]=v; return v
func think(dt:float,cars:Array,wet:float):
	var c=car; var w=c.world; var n=w.n; var a=profile(w,c,0.84); var b=profile(w,c,0.60); var i=c.idx
	# look for traffic
	var want=0.0; var follow=1e9; off_t-=dt
	for o in cars:
		if o==c or o.world!=w: continue
		var d=o.lapdist-c.lapdist
		if d>0.0 and d<9.0+c.speed*0.55 and o.speed<c.speed+2.0:
			var gap=absf(o.lat-c.lat)
			if gap<2.7: follow=minf(follow,maxf(o.speed+(d-6.5)*0.8,3.0) if d<14.0 else 1e9); var room_r=w.wd[i]*0.5-1.2-o.lat; var room_l=o.lat+w.wd[i]*0.5-1.2; want=(o.lat+2.8 if room_r>room_l else o.lat-2.8); off_t=1.2; off=want-line(w,i)
		elif absf(d)<5.5 and absf(o.lat-c.lat)<3.2: off+=signf(c.lat-o.lat)*dt*4.0; off_t=0.5
	if off_t<=0.0: off=move_toward(off,0.0,dt*1.6)
	var h=w.wd[i]*0.5-1.15; var la=5.0+c.speed*0.34; var j=posmod(i+int(la/w.step),n); var tl=clampf(line(w,j)+off+0.25*sin(c.dist_done*0.011+seed_),-h,h); var tp=w.P[j]+w.R[j]*tl; var d3=tp-c.pos; var x=d3.x*c.right.x+d3.z*c.right.z; var z=d3.x*c.fwd.x+d3.z*c.fwd.z; var ang=atan2(x,z); var L=maxf(sqrt(x*x+z*z),1.0); var dw=atan(2.0*c.wb*sin(ang)/L); var mu0=c.grip*lerpf(1.0,0.74,wet); var dm=clampf(atan(c.wb*mu0*9.81*1.15/maxf(c.speed*c.speed,1.0))+0.105,0.0,0.6)
	var ff=dw*(1.0+c.speed*c.speed*0.0009); c.steer=clampf(ff/dm*1.05,-1,1)
	var k=posmod(i+int((c.speed*0.10+2.0)/w.step),n); var vt=lerpf(a[k],b[k],clampf(wet*1.15,0,1))*skill*(1.0+0.012*sin(c.dist_done*0.004+seed_)); vt=minf(vt,follow); if absf(ang)>0.5: vt=minf(vt,14.0)
	if absf(c.lat)>h+0.15 and c.speed>12.0: vt*=0.86
	var e=vt-c.speed; c.thr=clampf(0.45+e*0.5,0,1) if e>-0.4 else 0.0; c.brk=clampf((-e-0.4)*0.6,0,1); var sl=absf(c.vlat)/maxf(c.speed,5.0); var dl=c.lat-line(w,i)-off; if absf(dl)>2.2 and dl*w.kl[i]>0.0 and absf(w.kl[i])>0.003: c.thr*=0.5; c.brk=maxf(c.brk,0.25 if c.speed>12.0 else 0.0)
	if sl>0.14: c.thr*=0.4
	if c.locked: c.thr=0.5+0.5*sin(c.dist_done+Time.get_ticks_msec()*0.004+seed_); return
	# recovery
	if c.speed<1.5 and rev<=0.0: stuck+=dt
	else: stuck=0.0
	if stuck>2.0: rev=1.6; stuck=0.0
	if rev>0.0: rev-=dt; c.thr=0.0; c.brk=1.0; c.steer=-c.steer
## safe corner speeds for a human car with cornering help (dry, wet)
static func guards(c:RCar): c.guard=profile(c.world,c,0.84*(1.0+0.20*c.help)); c.guardw=profile(c.world,c,0.62*(1.0+0.20*c.help))
static func line(w:RaceWorld,i:int)->float: return w.ln[i]
