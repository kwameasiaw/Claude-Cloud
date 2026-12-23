class_name RCar extends RefCounted
## Vehicle simulation, 120 Hz. Four contact patches with load transfer, combined-slip tyres, downforce,
## turbo/NA torque curves, sequential gearbox and analytic road/barrier contact against the track spline.
const G:=9.81
var key:String; var sp:Dictionary; var world:RaceWorld; var name:=""; var human:=-1
var pos:Vector3; var yaw:=0.0; var vel:Vector3; var vy:=0.0; var yr:=0.0; var fwd:=Vector3.FORWARD; var right:=Vector3.RIGHT; var up:=Vector3.UP
var idx:=0; var frac:=0.0; var lat:=0.0; var s:=0.0; var lapdist:=0.0; var lap:=0; var total:=0.0; var grade:=0.0; var bankv:=0.0; var ground:=0.0; var air:=0.0
# controls
var thr:=0.0; var brk:=0.0; var steer:=0.0; var hand:=0.0; var auto:=true; var assist:=1.0; var locked:=true; var nitro:=0.0
var gear:=1; var rpm:=900.0; var shift_t:=0.0; var hold:=0.0; var cut:=0.0; var shifted:=0; var limiter:=false; var turbo:=0.0
var speed:=0.0; var vx:=0.0; var vlat:=0.0; var ax:=0.0; var ay:=0.0; var delta:=0.0; var ws:=[0.0,0.0,0.0,0.0]; var spin:=[0.0,0.0,0.0,0.0]; var slip:=[0.0,0.0,0.0,0.0]; var surf:=[0,0,0,0]; var load:=[0.0,0.0,0.0,0.0]; var roll_a:=[0.0,0.0,0.0,0.0]
var pitch:=0.0; var roll:=0.0; var pv:=0.0; var rv:=0.0; var heave:=0.0; var hvv:=0.0; var bump:=0.0
var hit:=0.0; var hit_side:=0.0; var scrape:=0.0; var wet:=0.0; var puddle:=0.0; var damage:=0.0; var mu_mul:=1.0; var pow_mul:=1.0; var draft:=0.0
# cornering help, 0 (off) .. 1 (relaxed). Only ever set on human cars. guard = safe corner speed along the track
var help:=0.0; var guard:=PackedFloat32Array(); var guardw:=PackedFloat32Array(); var saving:=0.0
var wb:float; var a:float; var b:float; var iz:float; var ratios:=[]; var cda:float; var m:float; var red:float; var grip:float; var vtop:float
var lap_time:=0.0; var laps:=[]; var finished:=false; var finish_time:=0.0; var wrong:=0.0; var valid:=true; var ai=null; var offroad:=0.0; var dist_done:=0.0
signal lap_done(car)
const VT={"jesko":133.0,"huracan":90.3,"porsche":89.5,"f80":97.2,"chiron":117.0}
func setup(k:String,w:RaceWorld):
	key=k; sp=D.C[k]; world=w; m=sp.mass+75.0; wb=sp.wb; a=wb*(1.0-sp.fbal); b=wb*sp.fbal; iz=m*a*b*1.05; red=sp.red; grip=sp.grip; vtop=VT[k]
	cda=2.0*sp.kw*1000.0*0.88/(1.2*pow(vtop,3.0)); var fin=red*TAU/60.0*sp.rr/(vtop*1.05)/sp.gears[-1]; var first=red*TAU/60.0*sp.rr/27.0 # first gear runs to ~97 km/h
	var n=sp.gears.size(); var last=sp.gears[-1]*fin; ratios=[]; for i in n: ratios.append(first*pow(last/first,pow(float(i)/(n-1),0.88)))
func torque(r:float)->float:
	var x=r/red; var na=key=="huracan"; var lo=(0.62+0.38*smoothstep(0.12,0.72,x)) if na else (0.50+0.50*smoothstep(0.10,0.42,x)); if key in ["f80","porsche"]: lo=maxf(lo,0.72)
	return minf(sp.nm*lo,sp.kw*1000.0/maxf(r*TAU/60.0,1.0))*(1.0 if x<0.96 else lerpf(1.0,0.80,clampf((x-0.96)/0.04,0,1)))
func place(ss:float,l:float):
	var x=world.at(ss,l); pos=x.origin; var f=-x.basis.z; yaw=atan2(-f.x,-f.z); vel=Vector3.ZERO; yr=0; vy=0; idx=world.locate(pos,int(fposmod(ss,world.length)/world.step)); _frame(); s=fposmod(ss,world.length); lapdist=s if s<world.length*0.5 else s-world.length; ground=x.origin.y; pos.y=ground; gear=1; rpm=sp.idle; pitch=0; roll=0
func _frame(): fwd=Vector3(-sin(yaw),0,-cos(yaw)); right=Vector3(cos(yaw),0,-sin(yaw))
func _locate():
	idx=world.locate(pos,idx); var P=world.P; var T=world.T; var n=world.n; var i=idx; var d=pos-P[i]; var f=(d.x*T[i].x+d.z*T[i].z)/world.step
	if f<0: i=(i-1+n)%n; d=pos-P[i]; f=(d.x*T[i].x+d.z*T[i].z)/world.step
	f=clampf(f,0,1); var j=(i+1)%n; frac=f; var c=P[i].lerp(P[j],f); var R=world.R[i].lerp(world.R[j],f); lat=(pos.x-c.x)*R.x+(pos.z-c.z)*R.z; bankv=lerpf(world.bank[i],world.bank[j],f); grade=lerpf(world.gr[i],world.gr[j],f); ground=c.y+lat*bankv; var ns=(i+f)*world.step; idx=i; return ns
func shift(d:int):
	if shift_t>0.0: return
	var ng=clampi(gear+d,-1,ratios.size()); if ng==0: ng=d if d<0 and vx<4.0 else (1 if d>0 else gear)
	if ng==gear: return
	if ng<0 and vx>4.0: return
	if gear<0 and ng>0 and vx<-6.0: return
	if ng>0 and d<0 and absf(vx)/sp.rr*ratios[ng-1]*60.0/TAU>red*1.06: return
	gear=ng; shift_t=float(sp.shift)+0.07; shifted=d; hold=0.35
func auto_shift(d:int):
	if not auto: shift(d)
func reset_to_track():
	var ld=lapdist; var v=minf(speed,12.0); var x=world.at(s,clampf(lat,-2.5,2.5)); pos=x.origin; var f=-x.basis.z; yaw=atan2(-f.x,-f.z); _frame(); vel=fwd*v; vel.y=0; yr=0; vy=0; air=0; idx=world.locate(pos,idx); s=_locate(); lapdist=ld; gear=1; delta=0; valid=false
func _gearbox(dt:float,demand:float):
	shift_t=maxf(0,shift_t-dt); hold=maxf(0,hold-dt); var r=ratios[gear-1] if gear>0 else -ratios[0]*1.05; var wr=(ws[2]+ws[3])*0.5; if sp.drive>0.0: wr=lerpf(wr,(ws[0]+ws[1])*0.5,sp.drive)
	var er=absf(wr*r)*60.0/TAU; var launch=sp.idle+(red*0.62-sp.idle)*demand if gear==1 or gear<0 else sp.idle
	if locked: launch=sp.idle+(red*0.60-sp.idle)*thr
	var tgt=maxf(er,launch*(1.0-smoothstep(launch*0.7,launch*1.1,er)) if not locked else launch); tgt=maxf(tgt,sp.idle); rpm=lerpf(rpm,tgt,1.0-exp(-dt*(30.0 if shift_t<=0 else 45.0))); limiter=rpm>red*0.995; rpm=minf(rpm,red*1.015)
	if auto and not locked and hold<=0.0 and shift_t<=0.0 and gear>0:
		var x=er/red; var upx=lerpf(0.62,0.965,clampf(demand*1.25,0,1)) if brk<0.05 else 1.2; var sl=maxf(spin[2],spin[3])
		if gear<ratios.size() and x>upx and sl<0.25: shift(1)
		elif gear>1:
			var lower=x*ratios[gear-2]/ratios[gear-1]; var th=lerpf(0.42,0.80,clampf(demand*1.2,0,1)); if brk>0.2: th=0.84
			if lower<th: shift(-1); hold=0.16 if brk>0.2 else 0.3
	return r
func tick(dt:float):
	hit=maxf(0,hit-dt*3.0); scrape=maxf(0,scrape-dt*5.0); shifted=0; var prev=lapdist
	vx=vel.x*fwd.x+vel.z*fwd.z; vlat=vel.x*right.x+vel.z*right.z; speed=sqrt(vel.x*vel.x+vel.z*vel.z); var v2=speed*speed
	var throttle=thr; var brake=brk
	if locked: throttle=0.0; brake=1.0
	elif auto:
		if gear<0:
			if thr>0.1 and vx<0.0 and vx>-1.0 or thr>0.1 and vx>=-1.0: gear=1
			else: throttle=brk; brake=thr
		elif brk>0.3 and vx<0.6 and thr<0.1: gear=-1; throttle=brk; brake=0.0
	elif gear<0: throttle=thr; brake=brk
	var turn=clampf(steer,-1,1); var mum=mu_mul*(1.0+0.20*help)
	if help>0.0 and gear>0 and not locked:
		var hp=_helper(turn,throttle,brake); turn=hp.x; throttle=hp.y; brake=hp.z
	else: saving=0.0
	var ratio=_gearbox(dt,throttle)
	# steering: speed-sensitive lock plus counter-steer help
	var mu0=grip*mum*lerpf(1.0,lerpf(0.74,0.82,help),wet); var dmax=clampf(atan(wb*mu0*G*1.15/maxf(v2,1.0))+0.105,0.0,0.60); var beta=atan2(vlat,maxf(absf(vx),4.0)) if vx>2.0 else 0.0; var tgt=-turn*dmax-clampf(beta,-0.6,0.6)*(0.35+0.40*assist)*clampf(speed/12.0,0,1); tgt=clampf(tgt,-0.62,0.62); delta+=clampf(tgt-delta,-dt*4.5,dt*4.5) # +delta = left
	# loads
	var q=0.6*v2; var df=q*sp.cla*(1.0-0.25*draft); var gn=clampf((ground-pos.y)*60000.0/m*1.0,0.0,0.0); var N0=m*G; var vert=1.0; if air>0.02: vert=0.0
	vert*=1.0+clampf(hvv*0.12,-0.55,0.6); var Nf=(N0*sp.fbal*vert+df*0.44)-m*ax*0.42/wb*1.0; var Nr=(N0*(1.0-sp.fbal)*vert+df*0.56)+m*ax*0.42/wb; var tl=m*ay*0.42/sp.tf; Nf=maxf(Nf,0.0); Nr=maxf(Nr,0.0)
	load[0]=maxf(0,Nf*0.5+tl*0.52); load[1]=maxf(0,Nf*0.5-tl*0.52); load[2]=maxf(0,Nr*0.5+tl*0.48); load[3]=maxf(0,Nr*0.5-tl*0.48) # ay + = accelerating right -> left tyres loaded
	if air>0.02: for i in 4: load[i]=0.0
	# drive
	var eng=0.0; var rr=sp.rr; var boost=1.0
	if key!="huracan": turbo=lerpf(turbo,throttle*clampf(rpm/red*1.8,0.2,1.0),1.0-exp(-dt*(6.0 if throttle>turbo else 9.0))); boost=0.72+0.28*turbo
	if shift_t<=0.0 and not (limiter and throttle>0.5 and gear>0 and rpm>red*1.01): eng=torque(rpm)*throttle*boost*pow_mul
	if throttle<0.05 and gear>0 and shift_t<=0: eng-=sp.nm*0.10*(rpm/red)*clampf(absf(vx)/6.0,0,1)
	var Fd=eng*ratio*0.90/rr; if limiter and throttle>0.2 and rpm>=red: Fd*=0.15
	var hw=world.wd[idx]*0.5; var FX=0.0; var FY=0.0; var MZ=0.0; var cd=cos(delta); var sd=sin(delta); var fxw=0.0; bump=0.0; offroad=0.0; var side=[-1.0,1.0,-1.0,1.0]; var rT=world.T[idx]; var ca=fwd.x*rT.x+fwd.z*rT.z; var sa=right.x*world.R[idx].x+right.z*world.R[idx].z; var fr=fwd.x*world.R[idx].x+fwd.z*world.R[idx].z
	for i in 4:
		var front=i<2; var xo=a if front else -b; var yo=side[i]*(sp.tf if front else sp.tr)*0.5; var wl=lat+xo*fr+yo*sa; var aw=absf(wl); var mu=grip*mum; var drag=0.012; var sf=0
		if aw>hw+1.0:
			sf=2; offroad+=0.25
			if world.id=="tokyo": mu*=0.94*lerpf(1.0,0.72,wet)
			else: mu*=lerpf(lerpf(0.60,0.46,wet),lerpf(0.90,0.78,wet),help); drag=0.085; bump+=0.25
		elif aw>hw-0.1: sf=1; mu*=lerpf(0.97,0.66,wet); bump+=0.18
		else: mu*=lerpf(1.0,lerpf(0.76,0.84,help),wet)-0.10*puddle*clampf((speed-32.0)/35.0,0,1)
		surf[i]=sf; var N=load[i]; mu*=1.0-0.06*clampf(N/(m*G*0.25)-1.0,-0.5,2.0); var lim=mu*N
		var wvx=vx-yr*0.0+(-yr*yo)*-1.0*-1.0; wvx=vx+yr*yo; var wvy=vlat-yr*xo # yr + = left (ccw from above)
		if front: var t=wvx*cd-wvy*sd; wvy=wvy*cd+wvx*sd; wvx=t
		var al=atan2(wvy,maxf(absf(wvx),2.5)); var share=(sp.drive if front else 1.0-sp.drive)*0.5; var fx=Fd*share; var bf=brake*mu0*1.12*(m*G+df)*(0.60 if front else 0.40)*0.5
		if help>0.0: bf=minf(bf,lim*lerpf(0.96,0.52,smoothstep(0.08,0.75,absf(turn))*minf(help*1.6,1.0))) # ABS that always leaves grip for steering
		if hand>0.0 and not front: bf+=hand*N*1.4
		if help>0.0: fx=clampf(fx,-9e9,lim*lerpf(0.95,0.50,smoothstep(0.15,0.85,absf(turn))*help)) # power is fed in so it never pushes the car wide
		var dem=fx-signf(wvx)*minf(bf,absf(wvx)*m*0.25/dt)-wvx*0.0-signf(wvx)*drag*N*clampf(absf(wvx),0,1); var spn=0.0
		if absf(dem)>lim*0.97:
			var ex=(absf(dem)-lim*0.97)/maxf(lim,1.0); var tc=assist if (fx!=0.0 and absf(fx)>bf) else 0.85
			if hand>0.3 and not front: tc=0.0
			spn=clampf(ex*(1.0-tc*0.88),0.0,1.0); dem=signf(dem)*lim*(0.97-0.20*spn)
		spin[i]=lerpf(spin[i],spn,1.0-exp(-dt*12.0)); var k=clampf(1.0-pow(absf(dem)/maxf(lim,1.0),2.0),0.0,1.0); k=maxf(sqrt(k),0.30+0.35*assist*float(absf(fx)>bf)); k*=1.0-0.45*spin[i]
		var B=10.5 if front else 12.5; var fy=-lim*k*sin(1.42*atan(B*al)); if absf(wvx)<2.5 and absf(wvy)<1.5: fy=-clampf(wvy*m*0.25/dt*0.35,-lim,lim)
		slip[i]=lerpf(slip[i],maxf(absf(al)*clampf(speed/9.0,0,1)-0.11,0.0)*3.2+spin[i],0.25); fxw=dem
		var X=dem; var Y=fy
		if front: X=dem*cd+fy*sd; Y=fy*cd-dem*sd
		FX+=X; FY+=Y; MZ+=-xo*Y+yo*X
		var om=wvx/(sp.rf if front else rr); if spin[i]>0.02: om=om*(1.0+spin[i]*1.6*signf(fx*ratio)) if bf<absf(fx) else om*(1.0-spin[i]); if absf(fx)>bf and spin[i]>0.05: om+=signf(fx)*spin[i]*22.0
		if bf>lim*1.3 and hand>0.3 and not front: om=0.0
		ws[i]=lerpf(ws[i],om,0.35); roll_a[i]=fposmod(roll_a[i]+ws[i]*dt,TAU)
	# aero drag, gravity along slope
	var D=0.6*cda*(1.0-0.30*draft)*speed; FX-=D*vx; FY-=D*vlat*1.4; var gf=grade*ca+bankv*fr; var gl=grade*(right.x*rT.x+right.z*rT.z)+bankv*sa; FX-=m*G*gf*vert; FY-=m*G*gl*vert
	if assist>0.0 and speed>6.0 and vx>0: # stability control
		var rt=clampf(vx*delta/(wb*(1.0+v2*0.0011)),-mu0*G/maxf(speed,1.0),mu0*G/maxf(speed,1.0))
		if help>0.0 and hand<0.3: # hold the slide angle: full steering means full cornering, not a spin
			rt=clampf(rt,-0.93*mu0*G/speed,0.93*mu0*G/speed); var bs=atan2(vlat,vx)
			if bs*rt>0.0: rt*=1.0-0.85*help*smoothstep(0.045,0.13,absf(bs))
		MZ+=(rt-yr)*iz*3.6*assist
	MZ-=yr*iz*0.5
	var nax=FX/m; var nay=FY/m; ax=lerpf(ax,nax,1.0-exp(-dt*14.0)); ay=lerpf(ay,nay,1.0-exp(-dt*14.0)); vel+=(fwd*nax+right*nay)*dt; yr+=MZ/iz*dt; yr=clampf(yr,-4.5,4.5); yaw=wrapf(yaw+yr*dt,-PI,PI)
	if (brake>0.5 or locked) and speed<0.4 and throttle<0.05: vel=Vector3.ZERO; yr=0
	pos+=vel*dt; _frame(); var ns=_locate(); vertical(dt); barrier(dt); var ds=ns-s; if ds>world.length*0.5: ds-=world.length
	elif ds<-world.length*0.5: ds+=world.length
	s=ns; lapdist+=ds; dist_done+=ds; wrong=wrong+dt if ds<-0.02 and vx>3.0 else 0.0
	# body motion
	var pt=clampf(-ax*0.0026-grade*0.0,-0.045,0.045); var rt2=clampf(ay*0.0030,-0.05,0.05); pv+=((pt-pitch)*160.0-pv*17.0)*dt; pitch+=pv*dt; rv+=((rt2-roll)*150.0-rv*16.0)*dt; roll+=rv*dt
	if lapdist>=world.length: lap_done.emit(self)
## Cornering help. Returns (steer, throttle, brake). It never takes a line for you: it aims where you already are on the road.
func _helper(st:float,th:float,br:float)->Vector3:
	var w=world; var n=w.n; saving=0.0
	if vx<6.0: return Vector3(st,th,br)
	# where the road goes from here, keeping your own position across it
	var i2=(idx+int((5.0+speed*0.34)/w.step))%n; var hw=w.wd[idx]*0.5-1.1; var aim=w.P[i2]+w.R[i2]*clampf(lat,-hw,hw)-pos; var x=aim.x*right.x+aim.z*right.z; var z=aim.x*fwd.x+aim.z*fwd.z
	var ps=clampf(atan(2.0*wb*x/maxf(x*x+z*z,1.0))*(1.0+speed*speed*0.0009)/maxf(atan(wb*grip*G*1.15/(speed*speed))+0.105,0.02),-1,1)
	var R=w.R[idx]; var vl=vel.x*R.x+vel.z*R.z; var room=(hw-lat) if vl>0.0 else (hw+lat); var danger=smoothstep(1.1,0.25,room/maxf(absf(vl),0.05)) if room>0.0 else 1.0
	if absf(vl)<0.4 and room>0.0: danger=0.0
	var k=(0.62 if danger>0.0 and signf(ps)==-signf(vl) else 0.0)*danger; k=maxf(k,0.22 if st*ps>=-0.02 else 0.05)
	if hand<0.3: st=lerpf(st,ps,k*help)
	# too fast for the corner: lifting or braking always brings enough brake; on full throttle it only trims
	if guard.size()==n:
		var gk=(idx+int((speed*0.16+3.0)/w.step))%n; var vs=(lerpf(guard[gk],guardw[gk],clampf(wet*1.15,0,1)) if guardw.size()==n else guard[gk])*lerpf(1.10,1.03,help); var over=(speed-vs)/maxf(vs*0.09,1.0)
		if over>0.0:
			var f=clampf(over,0,1)*help; saving=f; th*=1.0-f*(0.85 if th>0.5 else 1.0); br=maxf(br,f*(0.55 if thr>0.5 and brk<0.05 else 1.0))
	return Vector3(st,th,br)
func vertical(dt:float):
	var gv=vel.x*world.T[idx].x+vel.z*world.T[idx].z; gv=gv*grade+(vel.x*world.R[idx].x+vel.z*world.R[idx].z)*bankv
	if air<=0.0:
		var na=(gv-vy)/dt; var prev=vy; vy=gv
		if na<-G*2.6 and speed>25.0: air=0.001; vy=prev-G*dt; pos.y+=vy*dt
		else: pos.y=ground; hvv=lerpf(hvv,clampf(na/G,-1.5,1.5)*3.0,0.10)
	else:
		vy-=G*dt; pos.y+=vy*dt; air+=dt
		if pos.y<=ground: var im=gv-vy; pos.y=ground; air=0.0; heave=-clampf(im*0.018,0,0.07); if im>2.5: hit=maxf(hit,im*0.06)
		vy=vy if air>0 else gv
	heave=lerpf(heave,clampf(-hvv*0.006,-0.03,0.03),1.0-exp(-dt*9.0))
func barrier(dt:float):
	var hl=2.25; var hwid=0.98; var R=world.R[idx]; var T=world.T[idx]; var fr=fwd.x*R.x+fwd.z*R.z; var rr=right.x*R.x+right.z*R.z; var ext=absf(fr)*hl+absf(rr)*hwid
	for sd in [1.0,-1.0]:
		var lim=(world.br[idx] if sd>0 else world.bl[idx])-ext; var pen=lat*sd-lim
		if pen>0.0:
			var n=R*-sd; pos+=n*pen; lat-=sd*pen; var vn=vel.x*n.x+vel.z*n.z
			if vn<0.0:
				var imp=-vn; vel+=n*imp*(1.0+lerpf(0.22,0.05,help)); var vt=vel.x*T.x+vel.z*T.z; var fd=minf(absf(vt),(imp*0.35+dt*5.0)*(1.0-0.65*help)); vel-=T*signf(vt)*fd
				hit_side=sd*signf(rr); if imp>1.2: hit=maxf(hit,clampf(imp*0.09,0,1.0)); damage+=imp*0.01
				# nose is turned back along the wall
				var tang=signf(vt)*(T.x*right.x+T.z*right.z); yr+=clampf(-tang*imp*0.35,-1.6,1.6)*(1.0-0.6*help); yr*=0.86
			scrape=clampf(speed/30.0,0,1)
## rigid move through the world gate
func warp(to:RaceWorld):
	var A=world.at(0,0); var B=to.at(0,0); var X=B*A.affine_inverse(); pos=X*pos; vel=X.basis*vel; fwd=X.basis*fwd; vel.y=0; fwd.y=0; fwd=fwd.normalized(); yaw=atan2(-fwd.x,-fwd.z); lapdist-=world.length; world=to; idx=0; _frame(); s=_locate(); pos.y=ground; vy=0; air=0
func xform()->Transform3D:
	var R=world.R[idx]; var T=world.T[idx]; var f=(fwd+Vector3.UP*(grade*(fwd.x*T.x+fwd.z*T.z)+bankv*(fwd.x*R.x+fwd.z*R.z))).normalized(); var r=(right+Vector3.UP*(grade*(right.x*T.x+right.z*T.z)+bankv*(right.x*R.x+right.z*R.z))).normalized(); up=r.cross(f).normalized(); return Transform3D(Basis(r,up,-f),pos+f*(a-wb*0.5))
## car against car
static func collide(p:RCar,o:RCar):
	if p.world!=o.world: return
	var d=o.pos-p.pos; if absf(d.y)>2.5: return
	d.y=0; if d.length_squared()>26.0: return
	# three discs per car
	var best=0.0; var bn=Vector3.ZERO; var bp=0.0; var bo=0.0
	for i in [-1.4,0.0,1.4]:
		var c=p.pos+p.fwd*i
		for j in [-1.4,0.0,1.4]:
			var e=o.pos+o.fwd*j-c; e.y=0; var l=e.length(); var pen=2.0-l
			if pen>best: best=pen; bn=e/maxf(l,0.01); bp=i; bo=j
	if best<=0.0: return
	var tm=p.m+o.m; p.pos-=bn*best*o.m/tm; o.pos+=bn*best*p.m/tm; var rv=(o.vel-p.vel).dot(bn)
	if rv<0.0:
		var J=-rv*1.15*p.m*o.m/tm; p.vel-=bn*J/p.m; o.vel+=bn*J/o.m; p.yr+=clampf((p.fwd*bp).cross(-bn*J).y/p.iz*0.55,-0.8,0.8); o.yr+=clampf((o.fwd*bo).cross(bn*J).y/o.iz*0.55,-0.8,0.8); var h=clampf(-rv*0.10,0,1); p.hit=maxf(p.hit,h); o.hit=maxf(o.hit,h)
