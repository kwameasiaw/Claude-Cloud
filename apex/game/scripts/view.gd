class_name View extends Node3D
## a player's eyes: chase / bonnet / bumper cameras, lens effects, rain and petals around the camera
var cam:Camera3D; var lm:ShaderMaterial; var rainp:GPUParticles3D; var petals:GPUParticles3D; var car:RCar; var vis:CarVis; var mode:=0; var ydir:=Vector3.FORWARD; var flash:=0.0; var shake:=0.0; var _pb:=Basis.IDENTITY; var pbit:=1<<18; var warm:=0; var orbit:=0.0; var intro:=0.0; var dist:=0.0; var look:=false; var fin:=0.0; var blur:=0.55; var t:=0.0; var fx_on:=true; var shake_on:=1.0; var _cp:=Vector3.ZERO; var lat_s:=0.0; var slowf:=0.0
func setup(i:int,q:int,split:bool):
	pbit=1<<(17+i); cam=Camera3D.new(); cam.near=0.08; cam.far=26000; cam.fov=60; add_child(cam); lm=RaceWorld.smat("post_tex" if split else "post_screen",{"samples":[5,7,9,12][q]})
	rainp=_em([500,900,1400,2200][q],0.42,Vector3(9,5,11)); var rq=QuadMesh.new(); rq.size=Vector2(0.012,0.85); rq.material=RaceWorld.smat("rain"); rainp.draw_pass_1=rq; rainp.local_coords=true; rainp.process_material.particle_flag_align_y=true
	petals=_em(260,5.0,Vector3(16,5,18)); petals.local_coords=false; var pq=QuadMesh.new(); pq.size=Vector2(0.055,0.04); var pm=StandardMaterial3D.new(); pm.albedo_color=Color(1.0,0.72,0.80); pm.cull_mode=BaseMaterial3D.CULL_DISABLED; pm.backlight_enabled=true; pm.backlight=Color(0.5,0.3,0.35); pq.material=pm; petals.draw_pass_1=pq; var m=petals.process_material; m.gravity=Vector3(0.5,-0.7,0.2); m.initial_velocity_min=0.2; m.initial_velocity_max=1.6; m.angular_velocity_min=-200; m.angular_velocity_max=200; m.particle_flag_rotate_y=true; m.turbulence_enabled=true; m.turbulence_noise_strength=0.8; m.scale_min=0.7; m.scale_max=1.5
func _em(n:int,life:float,ext:Vector3)->GPUParticles3D:
	var g=GPUParticles3D.new(); g.amount=n; g.lifetime=life; g.emitting=false; g.layers=pbit; g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.fixed_fps=0; g.interpolate=false; g.visibility_aabb=AABB(Vector3(-60,-40,-60),Vector3(120,80,120)); var m=ParticleProcessMaterial.new(); m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents=ext; m.spread=3; g.process_material=m; add_child(g); return g
func warp(X:Transform3D): cam.global_transform=X*cam.global_transform; ydir=X.basis*ydir; _cp=X*_cp; warm=3; flash=1.0; petals.restart()
func world_mask(b:int,env:Environment): cam.cull_mask=b|pbit; cam.environment=env
func update(dt:float,x:Transform3D,at:Atmos):
	t+=dt; var c=car; var v=c.vel; var sp=c.speed; var f=-x.basis.z; var o=x.origin; flash=maxf(0,flash-dt*(1.6 if flash<0.6 else 3.5)); shake=lerpf(shake,0.0,1.0-exp(-dt*6.0)); shake=maxf(shake,c.hit*0.8); var sk=(sp*sp*0.0000030+shake*0.075+c.bump*clampf(sp*0.0012,0,0.03)+c.scrape*0.006)*shake_on; var j=Vector3(sin(t*61.0)+sin(t*37.7),sin(t*53.0+1.0)+sin(t*29.3),0)*0.5*sk; var fov=60.0; var T:Transform3D
	var kph=clampf(sp/85.0,0,1.2)
	if intro>0.0: # sweeping hero shot on the grid
		var k=intro; var a=lerpf(0.35,2.6,k*0.5); var r=lerpf(5.2,6.4,k*0.4); var p=o+Basis(Vector3.UP,a)*(-f*-1.0)*-r*Vector3(1,0,1); p.y=o.y+lerpf(1.2,0.55,clampf(k*0.6,0,1)); T=Transform3D(Basis(),p).looking_at(o+Vector3.UP*0.62,Vector3.UP); fov=46.0; ydir=f
	elif fin>0.0:
		fin+=dt; var a=fin*0.32+0.6; var p=o+Vector3(sin(a),0,cos(a))*6.2; p.y=o.y+1.5+0.5*sin(fin*0.4); T=Transform3D(Basis(),p).looking_at(o+Vector3.UP*0.6,Vector3.UP); fov=50.0
	elif mode<2:
		var vd=Vector3(v.x,0,v.z); var want=(f.lerp(vd.normalized(),0.45) if sp>6.0 and c.vx>0 else f); want.y=0; want=want.normalized(); ydir=ydir.slerp(want,1.0-exp(-dt*(6.5+sp*0.05))).normalized() if ydir.dot(want)>-0.98 else want; var D0=(4.75 if mode==0 else 6.6)+kph*0.75-clampf(c.ax,-14,10)*0.020; dist=lerpf(dist,D0,1.0-exp(-dt*7.0)); var h=(1.42 if mode==0 else 2.05); var dd=ydir; if look: dd=-dd
		lat_s=lerpf(lat_s,clampf(c.ay*0.012,-0.25,0.25),1.0-exp(-dt*3.0)); var p=o-dd*dist+Vector3.UP*(h+f.y*-dist*0.55)+x.basis.x*lat_s; var fl=c.ground+0.35; p.y=maxf(p.y,fl); var tg=o+dd*4.5+Vector3.UP*(0.80+f.y*4.5*0.7); T=Transform3D(Basis(),p).looking_at(tg,Vector3.UP); T.basis=T.basis*Basis(Vector3.BACK,clampf(-c.roll*0.30-c.yr*0.012,-0.05,0.05)); fov=57.0+kph*17.0
	else:
		var L=Vector3(0,1.10,-0.55) if mode==2 else Vector3(0,0.62,-2.45); if c.key in ["huracan","jesko","f80"] and mode==2: L.y=1.06
		var rb=Basis(Vector3.RIGHT,c.pitch*0.7)*Basis(Vector3.BACK,-c.roll*0.8); T=x*Transform3D(rb,L+Vector3(0,c.heave,0))
		if look: T.basis=T.basis*Basis(Vector3.UP,PI)
		T.basis=T.basis*Basis(Vector3.UP,-c.steer*0.03); fov=64.0+kph*14.0; ydir=f
	T.origin+=T.basis*j; T.basis=T.basis*Basis(Vector3.BACK,j.x*0.12); cam.global_transform=T; cam.fov=fov
	# lens
	if warm>0: warm-=1; _pb=T.basis
	var vd2=T.basis.inverse()*v; var fo=Vector2(0.5,0.45)
	if vd2.z<-3.0: var tn=tan(deg_to_rad(fov*0.5)); var as_=float(cam.get_viewport().get_visible_rect().size.aspect()); fo=Vector2(0.5+vd2.x/-vd2.z/tn/as_*0.5,0.5-vd2.y/-vd2.z/tn*0.5); lm.set_shader_parameter("asp",as_)
	var db=_pb.inverse()*T.basis; _pb=T.basis; var k60=clampf((1.0/60.0)/maxf(dt,0.004),0.4,2.0); lm.set_shader_parameter("foe",fo.clamp(Vector2(-0.2,-0.2),Vector2(1.2,1.2))); lm.set_shader_parameter("pan",Vector2(db.z.x,-db.z.y)*0.42*k60*float(mode<4)); lm.set_shader_parameter("blur",blur)
	var ct=cam.unproject_position(o+Vector3.UP*0.62)/cam.get_viewport().get_visible_rect().size if not cam.is_position_behind(o) else Vector2(0.5,2); var rad=1.0/maxf(T.origin.distance_to(o),1.0)/tan(deg_to_rad(fov*0.5)); lm.set_shader_parameter("car",Vector4(ct.x,ct.y,rad*1.35*0.5/1.6*1.05,rad*0.95*0.5*1.1) if mode<2 or fin>0 or intro>0 else Vector4(0.5,1.05,0.36,0.30)); var inside=absf(c.lapdist)<84.0 or c.lapdist>c.world.length-84.0; slowf=lerpf(slowf,0.0 if inside else at.rain,1.0-exp(-dt*(4.0 if inside else 1.2))); lm.set_shader_parameter("drops",slowf*(0.55 if mode<2 else 1.0)); lm.set_shader_parameter("speed",kph); lm.set_shader_parameter("flash",flash*flash*0.85); lm.set_shader_parameter("flash_col",c.world.cfg.ca.lerp(Color(1,1,1),0.45)); lm.set_shader_parameter("t",fposmod(t,600.0)); 
	# rain falls through the camera's moving frame
	rainp.global_position=T.origin+Vector3.UP*2.0-T.basis.z*6.0+v*0.03; rainp.emitting=at.rain>0.03 and not inside; rainp.visible=not inside; rainp.amount_ratio=clampf(at.rain*1.2,0.05,1.0)
	if rainp.emitting: var rv=Vector3(1.5,-13.0,0.8)-v*0.8; var pm=rainp.process_material; pm.direction=rv.normalized(); pm.initial_velocity_min=rv.length()*0.95; pm.initial_velocity_max=rv.length()*1.05; pm.gravity=Vector3.ZERO; rainp.draw_pass_1.material.set_shader_parameter("bright",lerpf(0.55,0.16,at.night)); rainp.position-=rv*0.16
	petals.global_position=T.origin-T.basis.z*10.0+v*0.6; petals.emitting=c.world.id=="sakura" and not inside
