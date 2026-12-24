extends SceneTree
## Checks every turn arrow against the real shape of the road, in every destination.
## godot --headless -s scripts/arrowtest.gd
func _init():
	var bad:=0
	for id in D.WORLDS:
		var w:=RaceWorld.new(); w.load_track(id); var c:=RCar.new(); c.setup("f80",w); c.speed=60.0; var ok:=0; var no:=0; var l:=0; var r:=0
		for i in w.n:
			c.idx=i; var b:=Hud.bend(c); if b.x==0.0: continue
			var a:=(i+int(b.z/w.step))%w.n; var p:=(a-6+w.n)%w.n; var q:=(a+6)%w.n; var turn:=signf((w.T[q]-w.T[p]).dot(w.T[p].cross(Vector3.UP))) # + = the road goes right
			if turn==b.x: ok+=1
			else: no+=1
			if b.x>0: r+=1
			else: l+=1
		print("%s screen arrows %s: %d agree with the road, %d do not (%d left, %d right)"%["PASS" if no==0 and l>0 and r>0 else "FAIL",id,ok,no,l,r]); bad+=no; w.free()
	print("DONE" if bad==0 else "WRONG"); quit(0 if bad==0 else 1)
