extends SceneTree
# headless physics check: godot --headless -s scripts/simtest.gd -- car wet
func _init():
	var A=OS.get_cmdline_user_args(); var ws=[]; var t0=Time.get_ticks_msec()
	for id in D.WORLDS: var w=RaceWorld.new(); w.load_track(id); ws.append(w)
	print("tracks ",Time.get_ticks_msec()-t0); var c=RCar.new(); c.setup(A[0],ws[0]); c.place(-12,-2.8); c.locked=false; var dr=Driver.new(c,float(A[2]) if A.size()>2 else 1.0); c.wet=float(A[1]); var dt=1.0/120; var t=0.0; var z100=0.0; var lt=0.0; var vmax=0.0; var hits=0; var off=0.0; var maxsl=0.0; var ph=0.0; var wi=0; print("ratios ",c.ratios.map(func(x): return snappedf(x,.01))); var st=[false]
	c.lap_done.connect(func(k): st[0]=true)
	while t<900.0 and wi<6:
		dr.think(dt,[c],c.wet); c.tick(dt); t+=dt; lt+=dt; vmax=maxf(vmax,c.speed); if z100==0 and c.speed>27.78: z100=t
		if c.hit>0.2 and ph<=0.2: hits+=1; if hits<5: print("   hit s=",int(c.s)," v=",int(c.speed*3.6)," lat=",snappedf(c.lat,.1)," kl=",snappedf(ws[wi].kl[c.idx],.0001))
		ph=c.hit; off+=dt*c.offroad; maxsl=maxf(maxsl,absf(c.vlat)/maxf(c.speed,8))
		if st[0]: st[0]=false; print("%s lap %.1fs len %d avg %.0f km/h top %.0f hits %d offroad %.1fs slip %.2f air %.2f"%[ws[wi].id,lt,ws[wi].length,ws[wi].length/lt*3.6,vmax*3.6,hits,off,maxsl,c.air]); wi+=1; lt=0; vmax=0; hits=0; off=0; maxsl=0; if wi<6: c.warp(ws[wi])
	print(A[0]," 0-100 ",snappedf(z100,.01)," t=",snappedf(t,.1)," cpu ",Time.get_ticks_msec()-t0,"ms"); if wi<6: print("STOPPED world ",ws[wi].id," s=",c.s," v=",c.speed," gear=",c.gear," lat=",c.lat," yaw err", c.fwd.dot(c.world.T[c.idx]))
	quit()
