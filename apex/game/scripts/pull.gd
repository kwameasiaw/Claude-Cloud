extends SceneTree
## after a small disturbance, does the car settle? flat straight road; steer tap 0.3 s, or tiny constant stick offset, at several speeds and pedals
func _init():
	var w=RaceWorld.new(); w.load_track("riviera")
	for i in w.n: w.P[i]=Vector3(0,0,-i*w.step); w.T[i]=Vector3(0,0,-1); w.R[i]=Vector3(1,0,0); w.bank[i]=0.0; w.gr[i]=0.0; w.kl[i]=0.0; w.bl[i]=500.0; w.br[i]=500.0; w.wd[i]=900.0
	for asst in [1.0,0.55,0.0]:
		for k in D.CARS:
			var out=""
			for v in [25.0,45.0,70.0]:
				for ped in [[1.0,0.0],[0.0,0.0],[0.0,1.0]]:
					var r=[]
					for sg in [-1.0,1.0]:
						var c=RCar.new(); c.setup(k,w); c.place(20.0,0.0); c.locked=false; c.assist=asst; c.vel=c.fwd*v; c.gear=4; if "help" in c: c.help=0.0
						var t=0.0; var y1=0.0
						while t<2.3:
							c.steer=sg*0.35 if t<0.3 else 0.0; c.thr=ped[0]; c.brk=ped[1]; c.tick(1.0/120); t+=1.0/120
							if t<0.8: y1=c.yaw
						r.append([wrapf(c.yaw-y1,-PI,PI),c.yr])
					out+=" %.2f/%.2f"%[r[0][0],r[1][0]]
				out+=" |"
			print("A%.2f %s (thr,coast,brk drift after tap L/R rad) "%[asst,k],out)
	for k in D.CARS:
		var out=""
		for v in [25.0,45.0,70.0]:
			var c=RCar.new(); c.setup(k,w); c.place(20.0,0.0); c.locked=false; c.vel=c.fwd*v; c.gear=4; var t=0.0
			while t<3.0: c.steer=-0.02; c.thr=1.0; c.tick(1.0/120); t+=1.0/120
			out+=" yaw %.3f lat %.1f |"%[c.yaw,c.lat]
		print("STICK-0.02 ",k,out)
	quit()
