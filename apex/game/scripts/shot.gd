extends Node3D
# dev harness: -- world outprefix WxH quality  then shots "name,hour,weather,s,lat,up,yaw,pitch,car"
func _ready():
	var a=OS.get_cmdline_user_args(); var w=RaceWorld.new(); var t0=Time.get_ticks_msec(); var sz=a[2].split("x"); get_window().mode=Window.MODE_WINDOWED; get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED; get_window().size=Vector2i(int(sz[0]),int(sz[1])); var ql=int(a[3])
	w.bit=1; w.load_track(a[0]); add_child(w); w.build(1.0); print("build ",Time.get_ticks_msec()-t0)
	var at=Atmos.new(); add_child(at); at.setup(ql); var e=at.add_world(w); var c=Camera3D.new(); c.fov=62; c.far=24000; c.near=0.1; c.environment=e; add_child(c); var car=null
	for k in range(4,a.size()):
		var p=a[k].split(","); at.hour=float(p[1]); at.set_weather(p[2]); at.t=50.0
		if p[2]=="aurora": at.set_weather("dry"); at.cover=0.1
		at.envs[w.id].full=3; at.step(0.0); c.transform=w.at(float(p[3]),float(p[4]),float(p[5])); c.rotate_object_local(Vector3.UP,deg_to_rad(float(p[6]))); c.rotate_object_local(Vector3.RIGHT,deg_to_rad(float(p[7])))
		w.light_lamps(c.global_position,maxf(at.night,0.6 if at.storm>0.6 else 0.0)); get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_SMAA
		if car: car.free(); car=null
		if p.size()>8: car=CarVis.make(p[8]); add_child(car); car.transform=w.at(float(p[3])+7.0,-1.6)
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(a[1]+p[0]+".png"); print("done ",p[0]," ",Time.get_ticks_msec()-t0," prims ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
