class_name Atmos extends Node3D
## time of day + weather for every active destination
var hour:=14.0; var hour_rate:=0.0; var rain:=0.0; var wet:=0.0; var puddle:=0.0; var cover:=0.35; var storm:=0.0
var weather:="dry"; var plan:=[]; var t:=0.0; var envs:={}; var quality:=2; var split:=false; var night:=0.0; var sun_elev:=0.5; var lightning:=0.0; var _lt:=6.0; var _st:=0.0; signal thunder
static var vol:ImageTexture3D
func setup(q:int): quality=q
static func volume()->ImageTexture3D:
	if vol: return vol
	var im=(load("res://assets/tex/cloudvol.png") as Texture2D).get_image(); if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RG8); var a:Array[Image]=[]; for i in 64: a.append(im.get_region(Rect2i((i%8)*64,(i/8)*64,64,64)))
	vol=ImageTexture3D.new(); vol.create(Image.FORMAT_RG8,64,64,64,false,a); return vol
func add_world(w:RaceWorld):
	var c=w.cfg; var e=Environment.new(); var sm=RaceWorld.smat("sky",{"vol":volume(),"noise2":RaceWorld.tex("tex/noise"),"haze":c.haze,"haze_tint":c.haze_tint,"city_glow":c.city,"ground_col":Color(0.115,0.112,0.108).lerp(c.far_low,0.22),"scene":2.0 if w.id=="tokyo" else (0.0 if w.id in ["desert","iceland"] else 1.0),"scene_col":c.far_low,"neon":float(c.get("neon",0.0)),"steps":4})
	# clouds are ray-marched into a dome texture, a strip per frame
	var N=[1024,1536,2048,3072][quality] if not RaceWorld.lite else [768,1024,1536,2048][quality]; var vp=SubViewport.new(); vp.size=Vector2i(N,N); vp.disable_3d=true; vp.use_hdr_2d=true; vp.transparent_bg=true; vp.render_target_clear_mode=SubViewport.CLEAR_MODE_NEVER; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; add_child(vp)
	var dm=RaceWorld.smat("dome",{"vol":volume(),"noise2":RaceWorld.tex("tex/noise"),"haze":c.haze,"haze_tint":c.haze_tint,"city_glow":c.city,"steps":[34,48,64,80][quality],"size":float(N)}); var cr=ColorRect.new(); cr.material=dm; cr.size=Vector2(N,N); vp.add_child(cr); sm.set_shader_parameter("dome",vp.get_texture())
	e.background_mode=Environment.BG_SKY; e.sky=Sky.new(); e.sky.sky_material=sm; e.sky.radiance_size=Sky.RADIANCE_SIZE_256; e.sky.process_mode=Sky.PROCESS_MODE_REALTIME
	e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode=Environment.TONE_MAPPER_AGX; e.tonemap_white=6.0
	e.glow_enabled=true; e.glow_intensity=0.45; e.glow_strength=1.0; e.glow_bloom=0.0; e.glow_hdr_threshold=1.9; e.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	e.fog_enabled=true; e.fog_mode=Environment.FOG_MODE_EXPONENTIAL; e.fog_aerial_perspective=0.72; e.fog_sky_affect=0.0; e.fog_sun_scatter=0.12
	e.ssao_enabled=quality>=1 and not RaceWorld.lite; e.ssao_radius=1.1; e.ssao_intensity=2.2; e.ssao_power=1.5; e.ssr_enabled=quality>=1 and not RaceWorld.lite; e.ssr_max_steps=[0,48,72,110][quality]; e.ssr_fade_in=0.12; e.ssr_fade_out=0.8; e.ssr_depth_tolerance=0.6
	e.ssil_enabled=quality>=3; e.volumetric_fog_enabled=quality>=2 and not split; e.volumetric_fog_length=110.0; e.volumetric_fog_density=0.0; e.volumetric_fog_ambient_inject=0.25; e.volumetric_fog_anisotropy=0.55; e.volumetric_fog_sky_affect=0.0; e.volumetric_fog_temporal_reprojection_enabled=true
	e.adjustment_enabled=true; e.adjustment_contrast=1.06 if not RaceWorld.lite else 1.0; e.adjustment_saturation=1.12; e.tonemap_agx_contrast=1.25 if not RaceWorld.lite else 1.06
	var sun=DirectionalLight3D.new(); sun.layers=w.bit; sun.light_cull_mask=w.bit; sun.shadow_enabled=true; sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if quality>=1 and not split else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance=[90,150,210,300][quality]; sun.directional_shadow_split_1=0.06; sun.directional_shadow_split_2=0.18; sun.directional_shadow_split_3=0.45; sun.directional_shadow_blend_splits=true; sun.shadow_bias=0.04; sun.shadow_normal_bias=1.2; sun.light_angular_distance=0.5; sun.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY; sun.shadow_caster_mask=w.bit
	w.add_child(sun); envs[w.id]={"env":e,"sky":sm,"sun":sun,"w":w,"vp":vp,"dome":dm,"rect":cr,"row":0,"full":4,"tick":0}; return e
func set_weather(k:String):
	weather=k; plan=[]
	match k:
		"dry": cover=0.02; rain=0.0; wet=0.0; puddle=0.0; storm=0.0
		"overcast": cover=0.86; rain=0.0; wet=0.0; puddle=0.0; storm=0.45
		"wet": cover=0.95; rain=0.75; wet=1.0; puddle=0.85; storm=0.85
		"changeable": cover=0.22; rain=0.0; wet=0.0; puddle=0.0; storm=0.0
func force(r:float,w:float,c:float,s:float): rain=r; wet=w; puddle=maxf(0,w-0.2); cover=c; storm=s; weather="fixed"
func sun_dir(lat:float)->Vector3:
	var a=(hour-12.6)/24.0*TAU; var la=deg_to_rad(lat*0.62+6.0); var v=Vector3(-sin(a),cos(a)*cos(la)+0.03,cos(a)*sin(la)); return v.normalized().rotated(Vector3.UP,0.55)
func step(dt:float):
	t+=dt; hour=fposmod(hour+hour_rate*dt,24.0)
	if weather=="changeable":
		var p=fposmod(t/200.0+0.02,1.0) # sun -> cloud -> downpour -> clearing
		var target=smoothstep(0.20,0.34,p)*(1.0-smoothstep(0.62,0.74,p)); cover=lerpf(0.18,0.97,smoothstep(0.06,0.24,p)*(1.0-smoothstep(0.68,0.92,p))); storm=0.9*smoothstep(0.10,0.28,p)*(1.0-smoothstep(0.66,0.84,p)); rain=target*(0.75+0.25*sin(t*0.13))
	if weather!="fixed" and weather!="dry" and weather!="overcast":
		wet=clampf(wet+dt*(rain*0.040-(0.0095 if rain<0.05 else 0.0)),0,1); puddle=clampf(puddle+dt*(rain*0.016-(0.012 if rain<0.05 else 0.0)),0,1)
	lightning=maxf(0,lightning-dt*4.0)
	if storm>0.7 and rain>0.5:
		_lt-=dt; if _lt<0: _lt=randf_range(9,26); lightning=1.0; thunder.emit()
	var RS=RenderingServer; RS.global_shader_parameter_set("g_wet",wet); RS.global_shader_parameter_set("g_puddle",puddle); RS.global_shader_parameter_set("g_rain",rain); RS.global_shader_parameter_set("g_time",t); RS.global_shader_parameter_set("g_wind",0.7+1.2*storm)
	for k in envs: _apply(envs[k])
	RS.global_shader_parameter_set("g_night",night)
func _apply(o):
	var c=o.w.cfg; var s=sun_dir(c.lat); var el=s.y; var e:Environment=o.env; night=smoothstep(0.06,-0.12,el); sun_elev=el; o.w.night(maxf(night,storm*0.5 if storm>0.6 else 0.0))
	if not o.w.visible: return
	o.w.wet_mirror(quality>=1 and not split and (wet>0.12 or weather in ["wet","changeable"]))
	var sm:ShaderMaterial=o.sky; var dm:ShaderMaterial=o.dome; var N=o.vp.size.x; o.tick+=1
	if o.full>0: o.full-=1; o.rect.position=Vector2.ZERO; o.rect.size=Vector2(N,N); dm.set_shader_parameter("off",Vector2.ZERO)
	else: var hh=N/64; o.row=(o.row+hh)%N; o.rect.position=Vector2(0,o.row); o.rect.size=Vector2(N,hh); dm.set_shader_parameter("off",o.rect.position)
	var cv=clampf(cover+c.cloud*(1.0-storm),0.0,1.0); var moon=Vector3(-s.x*0.8,0.62,-s.z*0.8-0.25).normalized(); var L:DirectionalLight3D=o.sun; var warm=Color(1.0,0.96,0.90).lerp(Color(1.0,0.56,0.27),smoothstep(0.32,0.02,el))
	var ps={"sun_dir":s,"moon_dir":moon,"night":night,"coverage":cv,"storm":storm,"cloud_t":t*0.5+hour*30.0}
	for k in ps: dm.set_shader_parameter(k,ps[k])
	if o.tick%30==1 or o.full>0 or lightning>0.0 or o.get("lit",false):
		for k in ps: sm.set_shader_parameter(k,ps[k])
		sm.set_shader_parameter("aurora",c.get("aurora",0.0)*(1.0-storm)); sm.set_shader_parameter("exposure",1.0+lightning*1.2); o.lit=lightning>0.0
	var day=smoothstep(-0.035,0.06,el); var shade=1.0-0.90*storm; var hidden=lerpf(1.0,0.55,smoothstep(0.5,0.9,cv))
	if day>0.001: L.light_color=warm; L.light_energy=3.3*day*lerpf(0.72,1.0,smoothstep(0.03,0.35,el))*shade*hidden; L.look_at_from_position(Vector3.ZERO,-Vector3(s.x,maxf(s.y,0.035),s.z).normalized(),Vector3.UP); L.light_angular_distance=lerpf(0.5,4.0,storm)
	else: L.light_color=Color(0.55,0.68,1.0); L.light_energy=0.62*night*(1.0-storm*0.6); L.look_at_from_position(Vector3.ZERO,-moon,Vector3.UP)
	L.light_volumetric_fog_energy=lerpf(1.2,2.6,smoothstep(0.35,0.03,el)); L.light_energy+=lightning*1.5
	var fd=c.fog*(1.0+2.2*storm+5.0*rain+0.8*smoothstep(0.3,0.0,absf(el))); e.fog_density=fd; var fc=Color(0.55,0.66,0.80).lerp(Color(0.80,0.52,0.36),smoothstep(0.28,0.02,el)).lerp(Color(0.44,0.47,0.50),storm); fc=fc.lerp(Color(0.020,0.028,0.050)+c.city*0.05,night); e.fog_light_color=fc; e.fog_light_energy=lerpf(0.75,1.0,night)*(1.0-0.45*storm*(1.0-night)); e.fog_sun_scatter=0.16*day*(1.0-storm)
	e.volumetric_fog_density=0.0008+0.0035*smoothstep(0.35,0.02,absf(el))*(1.0-storm)+0.010*rain+0.0022*night; e.volumetric_fog_albedo=Color(0.9,0.92,0.95)
	e.ambient_light_sky_contribution=1.0-0.3*night; e.ambient_light_energy=lerpf(1.25 if RaceWorld.lite else 1.08,float(c.get("amb",1.5))*(1.35 if RaceWorld.lite else 1.9),night)*(1.0+0.9*storm*night+0.35*night); var gl=(Color(0.055,0.075,0.120)+c.city*0.75)/maxf(0.01,0.3*e.ambient_light_energy); gl.a=1.0; e.ambient_light_color=gl; e.tonemap_exposure=lerpf(lerpf(1.0,1.55,smoothstep(0.30,0.0,el)),1.45,night)*lerpf(1.0,1.95,storm*(1.0-night))*(lerpf(1.20,1.75,night) if RaceWorld.lite else 1.0+0.30*night); e.adjustment_saturation=lerpf(1.10,0.98,storm*0.7)*(0.92 if RaceWorld.lite else 1.0)
