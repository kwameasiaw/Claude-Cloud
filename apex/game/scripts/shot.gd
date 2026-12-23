extends Node3D
# dev harness: -- world hour weather s lat up file [w h]
func _ready():
	var a=OS.get_cmdline_user_args(); var w=RaceWorld.new(); var t0=Time.get_ticks_msec(); w.bit=1; w.load_track(a[0]); add_child(w); print("load ",Time.get_ticks_msec()-t0); w.build(1.0); print("build ",Time.get_ticks_msec()-t0)
	var at=Atmos.new(); add_child(at); at.setup(2); var e=at.add_world(w); at.hour=float(a[1]); at.set_weather(a[2]); at.t=50.0; at.step(0.0)
	var c=Camera3D.new(); c.fov=62; c.far=24000; c.near=0.1; c.environment=e; add_child(c); c.transform=w.at(float(a[3]),float(a[4]),float(a[5])); if a.size()>7: c.rotate_y(deg_to_rad(float(a[7])))
	if a.size()>8:
		var x=load("res://assets/cars/%s.glb"%a[8]).instantiate(); add_child(x); x.transform=w.at(float(a[3])+7.0,-1.6)
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(a[6]); print("done ",Time.get_ticks_msec()-t0," prims ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); get_tree().quit()
