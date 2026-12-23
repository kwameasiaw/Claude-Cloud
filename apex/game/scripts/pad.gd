extends SceneTree
func _init():
	var w=RaceWorld.new(); w.load_track("tokyo"); w.bl.fill(9999); w.br.fill(9999); w.wd.fill(9999); w.bank.fill(0); w.gr.fill(0)
	for k in D.CARS:
		var o=k+": "
		for v in [15.0,30.0,50.0,70.0]:
			for st in [0.6,0.8,1.0]:
				var c=RCar.new(); c.setup(k,w); c.place(50,0); c.locked=false; c.vel=c.fwd*v; c.gear=4; var mx=0.0; var mb=0.0
				for i in 240: c.steer=st; c.thr=clampf((v-c.speed)*0.5+0.2,0,1); c.tick(1.0/120); mx+=c.speed*c.yr/240.0; mb=maxf(mb,absf(c.vlat/c.speed))
				var ideal=c.grip*(9.81+0.6*c.sp.cla/c.m*v*v); o+="%.2f(%.2f) "%[absf(mx)/ideal,mb]
			o+="| "
		var c2=RCar.new(); c2.setup(k,w); c2.place(50,0); c2.locked=false; c2.vel=c2.fwd*60; c2.gear=6; var t=0.0; c2.tick(0.008); while c2.speed>1 and t<9: c2.brk=1; c2.tick(1.0/120); t+=1.0/120
		print(o," brake 216-0 ",snappedf(t,.01),"s = ",snappedf(60/t/9.81,.01),"g")
	quit()
