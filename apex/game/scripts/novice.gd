extends SceneTree
## a clumsy keyboard player: on/off keys, 0.2 s reactions, brakes late and hard while already turning. Counts barrier hits.
## godot --headless -s scripts/novice.gd -- <car> <wet> <help> [late] [abs-lift: 1 = never brakes, only lifts]
func _init():
	var A=OS.get_cmdline_user_args(); var help=float(A[2]); var late=float(A[3]) if A.size()>3 else 1.12; var lift=A.size()>4 and A[4]=="1"; var ws=[]; var tot=0; var sev=0.0; var T=0.0; var line=""
	for id in D.WORLDS:
		var w=RaceWorld.new(); w.load_track(id); var c=RCar.new(); c.setup(A[0],w); c.place(5,-2.0); c.locked=false; c.wet=float(A[1]); c.assist=1.0
		var prof=Driver.profile(w,c,lerpf(0.84,0.60,c.wet)); if "help" in c: c.help=help; c.guard=Driver.profile(w,c,lerpf(0.84,0.62,c.wet)*(1.0+0.20*help))
		var st=0.0; var key=0.0; var br=false; var go=true; var q=[]; var t=0.0; var tk=0.0; var hits=0; var ph=0.0; var done=[false]; var save=0.0; c.lap_done.connect(func(_k): done[0]=true); var dt=1.0/120; var big=0.0
		while not done[0] and t<260.0:
			tk-=dt
			if tk<=0.0:
				tk=0.10; var j=(c.idx+int((8.0+c.speed*0.55)/w.step))%w.n; var d=w.P[j]-c.pos; var ang=atan2(d.x*c.right.x+d.z*c.right.z,d.x*c.fwd.x+d.z*c.fwd.z); var lim=prof[(c.idx+int((c.speed*0.30+2.0)/w.step))%w.n]
				q.append([0.0 if absf(ang)<0.035 else signf(ang),c.speed>lim*late or (br and c.speed>lim*1.0),c.speed<lim*0.98]); if q.size()>2: var a=q.pop_front(); key=a[0]; br=a[1]; go=a[2]
			var rate=lerpf(4.2,1.9,clampf(c.speed/60.0,0,1)); if key==0.0 or key*st<0.0: rate=6.5
			st=move_toward(st,key,rate*dt); c.steer=st; c.thr=move_toward(c.thr,1.0 if go and not br else 0.0,dt*6.0); c.brk=move_toward(c.brk,1.0 if br and not lift else 0.0,dt*6.0); c.tick(dt); t+=dt
			if c.hit>0.2 and ph<=0.2: hits+=1; sev+=c.hit; if A.size()>5 and w.id==A[5]: print("  s=%d v=%d lat=%.1f kl=%.4f steer=%.2f thr=%.1f brk=%.1f prof=%d guard=%d vlat=%.1f hit=%.2f bl=%.1f br=%.1f wd=%.1f"%[c.s,c.speed*3.6,c.lat,w.kl[c.idx],c.steer,c.thr,c.brk,prof[c.idx]*3.6,(c.guard[c.idx]*3.6 if c.guard.size() else 0),c.vlat,c.hit,w.bl[c.idx],w.br[c.idx],w.wd[c.idx]])
			ph=c.hit
			if "saving" in c and c.saving>0.1: save+=dt
			if c.speed<1.0 and t>4.0: c.reset_to_track()
		line+="%s %d (%.0fs%s)  "%[id,hits,t,"" if save<0.1 else ", help %.0fs"%save]; tot+=hits; T+=t
	print("%s wet=%s help=%.1f late=%.2f lift=%s: HITS %d  time %.0f  | %s"%[A[0],A[1],help,late,lift,tot,T,line]); quit()
