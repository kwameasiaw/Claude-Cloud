extends SceneTree
## crash soak: races through world gates, restarts and returns to the menu, over and over. The engine prints
## "indexing did not unpair" when a light is freed while something still points at it (that is the v1.0 crash).
var m; var fails:=0
func w(n:int):
	for i in n:
		root.disable_3d=true
		for b in m.boxes: b.get_child(0).disable_3d=true
		if m.atmos:
			for k in m.atmos.envs: m.atmos.envs[k].vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		await process_frame
func _initialize(): root.disable_3d=true; m=load("res://main.tscn").instantiate(); root.add_child(m); run()
func run():
	root.disable_3d=true
	while m.state!="menu": await w(1)
	var gates=0; var R=int(m.auto.get("rounds","6"))
	for r in R:
		m.set_.mode=["race","duo","solo","practice"][r%4]; m.set_.laps=6; m.set_.rivals=5; m.set_.time="night" if r%2==0 else "sunset"; m.set_.wx="wet" if r%3==0 else "dry"; m.set_.tour=true
		m.start_race(); var n=0; root.disable_3d=true
		while m.state!="race" and n<3000: await w(1); n+=1
		for g in 5: # jump every car to just before its gate and let it drive through
			for c in m.cars:
				var L=c.world.length; c.place(L-60.0-m.cars.find(c)*9.0,0.0); c.lapdist=c.s; c.vel=c.fwd*60.0
			var ids=m.cars.map(func(c): return c.world.id)
			for k in 60: await w(1)
			for i in m.cars.size(): if m.cars[i].world.id!=ids[i]: gates+=1
		if r%3==2: m.start_race(); await w(30)
		m.to_menu(); await w(12)
		print("round ",r," mode ",m.set_.mode," gates so far ",gates)
	print("SOAK DONE gates ",gates); quit()
