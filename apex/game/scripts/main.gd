extends Node3D
## APEX World Tour: modes, race control, world gates, split screen
var cfg:={"quality":1,"dyn":true,"scale":0.7,"full":true,"blur":true,"shake":true,"vm":0.6,"vs":0.9,"ve":0.8,"input":"kb","kmh":true,"fps":false}
var set_:={"mode":"race","car1":0,"paint1":0,"auto1":true,"car2":3,"paint2":0,"auto2":true,"dest":0,"tour":false,"laps":3,"wx":"dry","time":"sunset","rivals":5,"diff":1,"assist":2,"guide":true,"help":2}
var best:={}; var worlds:={}; var tracks:={}; var atmos:Atmos; var snd:Snd; var ui:UI; var state:="boot"; var cars:=[]; var vis:=[]; var views:=[]; var huds:=[]; var inps:=[]; var laps:=3; var route:=[]; var show_pos:=true; var clock:=0.0; var count:=0.0; var lastc:=9; var paused:=false; var shown:=1; var layer:CanvasLayer; var hold:CanvasLayer; var boxes:=[]; var mcam:Camera3D; var mcar:CarVis; var mt:=0.0; var ghost:CarVis; var gdata:={}; var grec:=[]; var fpsl:Label; var X0:=[]; var X1:=[]; var skid:={}; var skn:={}; var probe:ReflectionProbe; var acc:=0.0; var accn:=0; var cap:=1.0; var stable:=0.0; var auto:={}; var posts:=[]; var endt:=0.0; var built_q:=-1; var busy:=false; var seq:=0
const NAMES=["ROSSI","TANAKA","MÜLLER","SILVA","NOVAK","DUBOIS","HARGREAVES"]
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS; RenderingServer.set_debug_generate_wireframes(false); _load(); atmos=Atmos.new(); add_child(atmos); atmos.setup(cfg.quality); atmos.thunder.connect(func(): get_tree().create_timer(randf_range(0.6,2.8)).timeout.connect(func(): snd.play("thunder%d"%(randi()%2),0.9)))
	snd=Snd.new(); add_child(snd); hold=CanvasLayer.new(); hold.layer=1; add_child(hold); layer=CanvasLayer.new(); layer.layer=5; add_child(layer); ui=UI.new(); ui.g=self; layer.add_child(ui); fpsl=Label.new(); fpsl.position=Vector2(12,6); fpsl.add_theme_font_override("font",load("res://assets/fonts/c700.woff2")); layer.add_child(fpsl); mcam=Camera3D.new(); mcam.far=26000; mcam.near=0.08; mcam.fov=42; add_child(mcam)
	probe=ReflectionProbe.new(); probe.size=Vector3(60,30,60); probe.box_projection=false; probe.interior=false; probe.enable_shadows=false; probe.update_mode=ReflectionProbe.UPDATE_ONCE; probe.max_distance=400; probe.visible=false; add_child(probe)
	for i in D.WORLDS: var w=RaceWorld.new(); w.load_track(i); tracks[i]=w
	for a in OS.get_cmdline_user_args():
		if a.contains("="): auto[a.split("=")[0]]=a.split("=")[1]
	for k in auto:
		if set_.has(k): set_[k]=type_convert(auto[k],typeof(set_[k])) if not set_[k] is bool else auto[k]=="1"
		if cfg.has(k): cfg[k]=type_convert(auto[k],typeof(cfg[k])) if not cfg[k] is bool else auto[k]=="1"
	apply_cfg()
	await loading([D.WORLDS[set_.dest]])
	if auto.has("start"): start_race()
	else: to_menu()
func _load():
	if OS.has_feature("web"):
		cfg.full=false; cfg.quality=0 if JavaScriptBridge.eval("/TV|Tizen|Web0S|webOS|BRAVIA|AFT|CrKey/i.test(navigator.userAgent)",true) else 1
	var f=ConfigFile.new(); if f.load("user://apex.cfg")!=OK: return
	for k in cfg: cfg[k]=f.get_value("cfg",k,cfg[k])
	for k in set_: set_[k]=f.get_value("set",k,set_[k])
	if not f.has_section_key("set","help"): set_.guide=true # first run after the 1.1 update: show the racing line
	best=f.get_value("best","laps",{})
func save(): 
	if auto.has("nosave"): return
	var f=ConfigFile.new(); for k in cfg: f.set_value("cfg",k,cfg[k])
	for k in set_: f.set_value("set",k,set_[k])
	f.set_value("best","laps",best); f.save("user://apex.cfg")
func quit(): save(); if not OS.has_feature("web"): get_tree().quit()
func _notification(w): if w==NOTIFICATION_WM_CLOSE_REQUEST: save()
func apply_cfg(rebuild:=false):
	var win=get_window()
	if not auto.has("shot"):
		var m=Window.MODE_FULLSCREEN if cfg.full else Window.MODE_WINDOWED
		if win.mode!=m: win.mode=m
	snd.vol("Music",cfg.vm*0.55); snd.vol("SFX",cfg.vs); snd.vol("Engine",cfg.ve); if rebuild and state=="menu": built_q=-1
	var s=cfg.scale if not cfg.dyn else ([0.60,0.66,0.72,0.80] if not RaceWorld.lite else [0.60,0.66,0.85,0.95])[cfg.quality]; cap=1.0; for x in _vps(): _vp(x,s)
func _vps()->Array:
	var o=[get_viewport()]
	for b in boxes: o.append(b.get_child(0))
	return o
func _vp(x:Viewport,s:float):
	if RaceWorld.lite:
		x.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR; x.scaling_3d_scale=s; x.msaa_3d=Viewport.MSAA_2X if cfg.quality<2 else Viewport.MSAA_4X; x.mesh_lod_threshold=[3.0,2.0,1.2,0.8][cfg.quality]; x.positional_shadow_atlas_size=[1024,1024,2048,2048][cfg.quality]; RenderingServer.directional_shadow_atlas_set_size([1536,2048,3072,4096][cfg.quality],true); RenderingServer.directional_soft_shadow_filter_set_quality([1,1,2,2][cfg.quality]); return
	x.scaling_3d_mode=Viewport.SCALING_3D_MODE_METALFX_SPATIAL if RenderingServer.get_current_rendering_driver_name()=="metal" else Viewport.SCALING_3D_MODE_FSR; x.scaling_3d_scale=s; x.fsr_sharpness=0.35; x.screen_space_aa=Viewport.SCREEN_SPACE_AA_SMAA if cfg.quality>0 else Viewport.SCREEN_SPACE_AA_FXAA; x.msaa_3d=Viewport.MSAA_DISABLED; x.use_debanding=true; x.mesh_lod_threshold=[2.5,1.6,1.0,0.7][cfg.quality]; x.positional_shadow_atlas_size=[1024,2048,2048,4096][cfg.quality]
	RenderingServer.directional_shadow_atlas_set_size([2048,3072,4096,6144][cfg.quality],true); RenderingServer.directional_soft_shadow_filter_set_quality([1,2,3,3][cfg.quality]); RenderingServer.positional_soft_shadow_filter_set_quality([1,1,2,3][cfg.quality])
# ---------------------------------------------------------------- worlds
func touring()->bool: return set_.mode in ["race","solo","duo"] or set_.tour
func fix_setup():
	if set_.mode=="race": set_.rivals=clampi(set_.rivals,1,7)
	elif set_.mode=="duo": set_.rivals=mini(set_.rivals,6)
	if set_.mode=="practice": set_.guide=true
func world_for(lap:int)->RaceWorld: return worlds.get(route[lap%route.size()],tracks[route[lap%route.size()]])
func loading(ids:Array):
	busy=true; state="loading"; ui.page="loading"; ui.showing=true; ui.tip=["The racing surface is wettest in the wheel ruts. Look for a drier line.","Follow a rival closely on the straights: the slipstream is worth 15 km/h.","Brake in a straight line, turn in, then feed the power back.","The gate at the end of each lap leads to the next destination. Keep it flat.","In changeable weather the rain comes in waves. Watch the sky ahead."][randi()%5]
	if built_q!=cfg.quality:
		for k in worlds: worlds[k].queue_free()
		worlds={}; for k in atmos.envs: atmos.envs[k].vp.queue_free()
		atmos.envs={}; atmos.setup(cfg.quality); built_q=cfg.quality; skid={}
	var new=ids.filter(func(i): return not worlds.has(i))
	var n=0.0; var tot=maxf(new.size()*11.0,1.0); ui.prog=0.0
	for i in ids: worlds.get(i,tracks[i]).visible=false
	for i in new:
		ui.loadt=D.W[i].title; ui.loads=D.W[i].sub; for k in 2: await get_tree().process_frame
		var w=RaceWorld.new(); w.load_track(i); w.bit=1<<D.WORLDS.find(i); add_child(w); w.visible=false; w.q=[0.45,0.7,1.0,1.25][cfg.quality]
		for f in w.steps(): f.call(); n+=1; ui.prog=n/tot; await get_tree().process_frame
		atmos.add_world(w); worlds[i]=w; tracks[i]=w; _skids(w)
		w.visible=true; mcam.current=true; mcam.environment=atmos.envs[i].env; mcam.cull_mask=w.bit; _sky()
		for k in (3 if not auto.has("fast") else 1): mcam.global_transform=w.at(140+k*600,0,2.2); atmos.step(0.0); await get_tree().process_frame
		w.visible=false; n+=1; ui.prog=n/tot
	busy=false; _dbg("loaded")
func _dbg(m): if auto.size()>0: print("[%d ms] %s"%[Time.get_ticks_msec(),m])
func _sky():
	var T=UI.TM[ui.idx(UI.TM,set_.time)]; atmos.hour=float(T[2]); atmos.hour_rate=0.0; atmos.t=0.0; atmos.set_weather(set_.wx)
	for k in atmos.envs: atmos.envs[k].full=2; atmos.envs[k].tick=0
func _skids(w:RaceWorld):
	var mm=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_colors=true; var q=PlaneMesh.new(); q.size=Vector2(1,1); mm.mesh=q; mm.instance_count=1400; mm.visible_instance_count=0; var m=StandardMaterial3D.new(); m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color=Color(0.008,0.008,0.009); m.vertex_color_use_as_albedo=true; m.roughness=0.5; var x=MultiMeshInstance3D.new(); x.multimesh=mm; x.material_override=m; x.layers=w.bit; x.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.custom_aabb=AABB(Vector3(-2048,-60,-2048),Vector3(4096,900,4096)); w.add_child(x); skid[w.id]=mm; skn[w.id]=0
func _mark(c:RCar,i:int,a:float):
	var mm:MultiMesh=skid.get(c.world.id); if not mm: return
	var fr=i<2; var p=c.pos+c.fwd*(c.a if fr else -c.b)+c.right*((-0.5 if i%2==0 else 0.5)*(c.sp.tf if fr else c.sp.tr)); var L=maxf(c.speed/30.0*1.25,0.3); var d=(c.vel.normalized() if c.speed>1 else c.fwd); d.y=c.grade*d.dot(c.world.T[c.idx])+c.bankv*d.dot(c.world.R[c.idx]); d=d.normalized(); var r=d.cross(Vector3.UP).normalized(); p.y=c.ground+(p-c.pos).dot(c.world.R[c.idx])*c.bankv+(p-c.pos).dot(c.world.T[c.idx])*c.grade+0.014; var k=skn[c.world.id]; mm.set_instance_transform(k%1400,Transform3D(Basis(r*0.27,Vector3.UP,-d*L),p)); mm.set_instance_color(k%1400,Color(1,1,1,a)); skn[c.world.id]=k+1; mm.visible_instance_count=mini(k+1,1400)
# ---------------------------------------------------------------- menu
func on_page(_p): pass
func to_menu(setup:=false):
	seq+=1; _clear(); state="menu"; ui.showing=true; ui.stack=[]; ui.page="main"; ui.sel=0; ui.an=0
	if setup: ui.go("setup")
	snd.song("menu"); await preview_world(); show_car(1); save()
func preview_world():
	if busy: return
	var i=D.WORLDS[set_.dest]; var pg=ui.page
	if not worlds.has(i) or built_q!=cfg.quality:
		await loading([i]); ui.page=pg; state="menu"
	for k in worlds: worlds[k].visible=k==i
	mcam.current=true; mcam.environment=atmos.envs[i].env; mcam.cull_mask=worlds[i].bit; preview_sky(); show_car(shown)
func preview_sky():
	_sky()
	if set_.time=="cycle": atmos.hour_rate=0.6
	if set_.wx=="changeable": atmos.t=60.0
func show_car(p:int):
	shown=p
	if state!="menu": return
	if mcar: mcar.free()
	var w=worlds[D.WORLDS[set_.dest]]; mcar=CarVis.make(D.CARS[set_["car%d"%p]],set_["paint%d"%p],w.bit,true); add_child(mcar); mcar.transform=w.at(176,1.2); mcar.w[0].rotation.y=0.35; mcar.w[1].rotation.y=0.35; get_viewport().msaa_3d=Viewport.MSAA_4X if cfg.quality>0 else Viewport.MSAA_2X
	for L in [[Vector3(-4.2,4.6,-3.4),0.9,Color(1,0.97,0.92)],[Vector3(4.4,4.2,-1.0),0.7,Color(0.86,0.93,1.0)],[Vector3(0.5,4.8,4.6),0.7,Color(1,0.95,0.88)]]: # showroom softboxes
		var l=OmniLight3D.new(); l.position=L[0]; l.light_energy=L[1]; l.light_color=L[2]; l.omni_range=9.5; l.light_size=0.8; l.light_volumetric_fog_energy=0.0; l.light_specular=0.0; l.layers=w.bit; l.light_cull_mask=w.bit; mcar.add_child(l)
func _menu(dt):
	mt+=dt; var w=worlds.get(D.WORLDS[set_.dest])
	if not w or not mcar: return
	var gar=ui.page.begins_with("garage"); var a=mt*(0.22 if gar else 0.09)+2.6; var r=6.5 if gar else 6.9; var c=mcar.transform; var o=c.origin+Vector3.UP*0.62; var p=o+Vector3(sin(a)*r,0.45+0.35*sin(mt*0.13),cos(a)*r); mcam.fov=44; mcam.transform=Transform3D(Basis(),p).looking_at(o,Vector3.UP); mcam.h_offset=-1.0 if gar else -1.25; mcam.v_offset=0.25; w.light_lamps(p,maxf(atmos.night,0.6 if atmos.storm>0.6 else 0.0)); var on=atmos.night>0.12 or atmos.rain>0.3
	for l in mcar.heads: l.visible=on
	mcar.drl.emission_energy_multiplier=5.0; _probe(mcar.global_position+Vector3.UP*0.9,w,0.4)
var _pt:=0.0
func _probe(p:Vector3,w:RaceWorld,every:float):
	if cfg.quality<2: probe.visible=false; return
	probe.visible=true; probe.cull_mask=w.bit; _pt-=get_process_delta_time()
	if _pt<0: _pt=every; probe.global_position=p; probe.origin_offset=Vector3(0,randf()*0.001,0)
# ---------------------------------------------------------------- race
func _clear():
	for v in vis: v.queue_free()
	for v in views: v.queue_free()
	for h in huds+posts: h.queue_free()
	posts=[]
	for b in boxes: b.queue_free()
	vis=[]; views=[]; huds=[]; boxes=[]; cars=[]; inps=[]
	if ghost: ghost.queue_free(); ghost=null
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if not RaceWorld.lite else Viewport.MSAA_2X
	if mcar: mcar.queue_free(); mcar=null
	snd.clear(); atmos.split=false; get_viewport().disable_3d=false
	for k in skid: skid[k].visible_instance_count=0; skn[k]=0
const HELP=[0.0,0.75,1.0]
func set_help(d:int):
	set_.help=clampi(set_.help+d,0,2)
	for c in cars:
		if c.human>=0 and not c.finished: c.help=HELP[set_.help]; Driver.guards(c)
func start_race():
	seq+=1; var my=seq; _clear(); save(); var s=set_; var two=s.mode=="duo"; laps=s.laps if s.mode in ["race","solo","duo"] else 999; route=[]
	for i in (6 if touring() else 1): route.append(D.WORLDS[(s.dest+i)%6])
	if laps<6: route=route.slice(0,maxi(laps,1))
	show_pos=s.mode in ["race","duo"]; await loading(route)
	if my!=seq: return
	snd.song("race%d"%(1+randi()%2)); _sky(); atmos.hour_rate=0.0
	if s.time=="cycle": atmos.hour_rate=clampf(18.0/(minf(laps,6)*108.0),0.02,0.16)
	var hn=2 if two else 1; var riv=s.rivals if s.mode in ["race","duo"] else 0; var N=hn+riv; var w0=worlds[route[0]]; var picks=range(8).map(func(i): return (s.car1+1+i)%5)
	# rivals fill the front of the grid
	for i in N:
		var h=i-riv; var c=RCar.new(); var pl=h>=0; var ck=D.CARS[s.car1 if h==0 else (s.car2 if h==1 else picks[i])]; c.setup(ck,w0); c.human=h if pl else -1; c.name=("PLAYER %d"%(h+1) if two else "YOU") if pl else NAMES[i]; c.place(w0.length-13.0-i*8.2,-2.7 if i%2==0 else 2.7); c.lapdist=c.s-w0.length; c.total=c.lapdist; c.lap_done.connect(_lap); cars.append(c)
		var v=CarVis.make(ck,(s.paint1 if h==0 else s.paint2) if pl else 1+(i*5+3)%(D.PAINTS.size()-1),w0.bit,pl); add_child(v); vis.append(v); X0.resize(N); X1.resize(N); X0[i]=c.xform(); X1[i]=X0[i]
		if not pl: Driver.new(c,UI.DF[s.diff][1]*(1.0+0.012*(riv-i)-0.02)).balance(D.CARS[s.car1]); c.grip*=1.0+HELP[s.help]*[0.0,0.04,0.09,0.13][s.diff] # rivals keep pace with a helped player
		else: c.auto=s.auto1 if h==0 else s.auto2; c.assist=[0.0,0.55,1.0][s.assist]; c.help=HELP[s.help]
		snd.add_car(c,pl,i)
		if auto.has("skip"): c.place(w0.length-float(auto.skip)-i*8.2,-2.7 if i%2==0 else 2.7); c.lapdist=c.s; c.vel=c.fwd*55.0; X0[i]=c.xform(); X1[i]=X0[i]
	var pads=Input.get_connected_joypads()
	if two: inps=[Inp.new(pads[0]),Inp.new(pads[1])] if pads.size()>1 else ([Inp.new("kb1"),Inp.new(pads[0])] if pads.size()==1 else [Inp.new("kb1"),Inp.new("kb2")])
	else: inps=[Inp.new(cfg.input)]
	atmos.split=two
	for h in hn:
		var c=cars[riv+h]; var v=View.new(); v.car=c; v.vis=vis[riv+h]; v.intro=3.6; v.blur=0.55 if cfg.blur else 0.0; v.mode=int(auto.get("cam","0")); v.ydir=c.fwd
		if two:
			var b=SubViewportContainer.new(); b.stretch=true; b.position=Vector2(0,h*501); b.size=Vector2(ui.size.x,ui.size.y*0.5-1); hold.add_child(b); var sv=SubViewport.new(); b.add_child(sv); sv.world_3d=get_viewport().world_3d; boxes.append(b); sv.add_child(v); _vp(sv,0.75)
		else: add_child(v)
		v.setup(h,cfg.quality); v.cam.current=true
		var pr=ColorRect.new(); pr.material=v.lm; pr.set_anchors_preset(Control.PRESET_FULL_RECT); pr.mouse_filter=Control.MOUSE_FILTER_IGNORE
		if two: boxes[h].get_child(0).add_child(pr)
		else: hold.add_child(pr); posts.append(pr)
		views.append(v); var hd=Hud.new(); hd.v=v; hd.g=self; hold.add_child(hd); huds.append(hd)
		if two: hd.set_anchors_preset(Control.PRESET_TOP_LEFT); hd.position=Vector2(0,h*ui.size.y*0.5); hd.size=Vector2(ui.size.x,ui.size.y*0.5-1); hd.clip_contents=true
	if two: get_viewport().disable_3d=true
	if s.mode=="trial": _load_ghost()
	for h in hn: # corner speeds for every destination are worked out now, so the gates stay smooth
		var c=cars[riv+h]; var w1=c.world
		for i in route: c.world=worlds[i]; Driver.guards(c)
		c.world=w1; Driver.guards(c)
	for i in route:
		if s.guide: worlds[i].make_guide(Driver.profile(worlds[i],cars[riv],0.84*(1.0+0.20*cars[riv].help)))
		elif worlds[i].guide: worlds[i].guide.queue_free(); worlds[i].guide=null
	_enter()
	for i in 3: await get_tree().process_frame
	if my!=seq: return
	for h in huds: h.title(w0)
	if not two and cfg.input=="mouse" and DisplayServer.get_name()!="headless": get_viewport().warp_mouse(get_viewport().get_visible_rect().size*0.5) # pointer starts dead centre = straight ahead
	state="grid"; count=6.4 if not auto.has("fast") else 0.6; lastc=9; clock=0; ui.showing=false; grec=[]; endt=0; acc=0; accn=0
func _enter():
	var on={}
	for v in views: var w=v.car.world; on[w.id]=1; v.world_mask(w.bit,atmos.envs[w.id].env)
	for k in worlds: worlds[k].visible=on.has(k)
	for k in atmos.envs: atmos.envs[k].tick=0
	for v in views: # label the gate with what lies beyond it
		var c=v.car; var nx=world_for(c.lap+1) if c.lap+1<laps else null; var wl=worlds[c.world.id]
		if wl.next_label: wl.next_label.text=("NEXT  ›  "+nx.cfg.title) if nx and nx!=c.world else ("FINISH" if c.lap+1>=laps else "NEXT LAP")
		if wl.portal_mat: wl.portal_mat.set_shader_parameter("ca",(nx if nx else c.world).cfg.ca)
func bkey(c:RCar)->String: return c.world.id+"|"+c.key
func best_for(c:RCar)->float: return best.get(bkey(c),0.0)
func order()->Array: var o=cars.duplicate(); o.sort_custom(func(a,b): return (a.finish_time<b.finish_time if a.finished and b.finished else a.finished) if a.finished or b.finished else a.total>b.total); return o
func pos_of(c:RCar)->int: return order().find(c)+1
func _lap(c:RCar):
	var h=c.human; c.laps.append(c.lap_time); var hd=huds[h] if h>=0 else null
	if h>=0:
		var b=best_for(c); var rec=c.valid and (b<=0 or c.lap_time<b)
		if rec:
			best[bkey(c)]=c.lap_time; snd.play("best",0.7); save()
			if set_.mode=="trial": _save_ghost(c)
		hd.say(Hud.ft(c.lap_time),("NEW RECORD" if b<=0 else "NEW RECORD  %.3f"%(c.lap_time-b)) if rec else ("%+.3f to your best"%(c.lap_time-b) if c.valid else "LAP NOT COUNTED"),3.2)
	c.lap_time=0; c.valid=true
	if c.lap+1>=laps:
		c.finished=true; c.finish_time=clock; c.lap+=1; c.lapdist-=c.world.length; c.total+=0.0
		if h>=0: c.help=0.0; Driver.new(c,0.80); views[h].fin=0.01; hd.say("FINISH" if not show_pos else ["WINNER","SECOND","THIRD"][pos_of(c)-1] if pos_of(c)<=3 else "P%d"%pos_of(c),"",6.0); snd.play("best",0.8,0.8)
		return
	c.lap+=1; var to=world_for(c.lap)
	if to!=c.world:
		var A=c.world.at(0,0); var X=to.at(0,0)*A.affine_inverse(); c.warp(to); var i=cars.find(c)
		if h>=0: Driver.guards(c)
		X0[i]=X*X0[i]; X1[i]=c.xform(); vis[i].set_bit(worlds[to.id].bit if worlds.has(to.id) else 1)
		if vis[i].smoke: vis[i].smoke.restart(); vis[i].spray.restart()
		if h>=0: views[h].warp(X); snd.play("gate",0.9); hd.title(to); inps[h].rumble(0.4,0.8,0.35); _enter.call_deferred()
	else:
		c.lapdist-=c.world.length
		if h>=0: _enter.call_deferred()
	if h>=0 and set_.mode=="trial": grec=[]; _load_ghost()
func _physics_process(dt):
	var u0=Time.get_ticks_usec(); _phys(dt); tp+=Time.get_ticks_usec()-u0
var tp:=0; var tq:=0; var ts:=0
func _phys(dt):
	if paused or state not in ["grid","race","done"]: return
	if state=="grid":
		if count<=0.0:
			state="race"; snd.play("go",0.9)
			for c in cars: c.locked=false
			for h in huds: h.big="GO"; h.bigt=1.0
	else: clock+=dt
	for i in cars.size():
		var c:RCar=cars[i]; c.wet=atmos.wet; c.puddle=atmos.puddle
		if c.human>=0 and not c.finished:
			var inp=inps[c.human]; var o=inp.poll(dt,c.speed,state=="grid")
			if auto.has("ai"): (c.ai if c.ai else Driver.new(c,0.97)).think(dt,cars,atmos.wet)
			else: c.thr=o.thr; c.brk=o.brk; c.steer=o.steer; c.hand=o.hand
			if auto.has("ai"): c.auto=true
			if o.up: c.auto_shift(1)
			if o.down: c.auto_shift(-1)
			if o.cam: views[c.human].mode=(views[c.human].mode+1)%4
			views[c.human].look=o.look
			if o.reset and state!="grid": c.reset_to_track()
			if c.hit>0.25 and c.hit>c.get_meta("ph",0.0)+0.1: inp.rumble(c.hit,c.hit,0.22)
			c.set_meta("ph",c.hit)
			if c.offroad>0.9 and c.speed>8: if c.valid and c.offroad>=1.0: c.valid=false; _dbg('invalid s=%d lat=%.1f'%[int(c.lapdist),c.lat])
		elif c.ai: c.ai.think(dt,cars,atmos.wet)
		c.draft=0.0
		for o in cars:
			if o==c or o.world!=c.world: continue
			var d=o.lapdist-c.lapdist
			if d>4.0 and d<38.0 and absf(o.lat-c.lat)<1.9: c.draft=maxf(c.draft,(1.0-d/38.0))
		if c.ai and c.human<0 and show_pos:
			var lead=-1e9
			for o in cars: lead=maxf(lead,o.total if o.human>=0 else -1e9)
			c.pow_mul=c.ai.tune*(1.0+clampf((lead-c.total)/900.0,-0.07,0.05)*(1.0 if set_.diff<3 else 0.3))
	for i in cars.size():
		var c=cars[i]; X0[i]=X1[i]; c.tick(dt); X1[i]=c.xform()
		if state!="grid" and not c.finished: c.lap_time+=dt
	for i in cars.size():
		for j in range(i+1,cars.size()): RCar.collide(cars[i],cars[j])
	for c in cars:
		c.total=c.lapdist
		for l in c.lap: c.total+=world_for(l).length
	if state!="grid": _ghost_tick()
	acc_mark-=dt
	if acc_mark<=0.0:
		acc_mark=1.0/30.0
		for c in cars:
			if c.speed<4.0 or c.wet>0.4 or c.offroad>0.1: continue
			for i in 4:
				if c.slip[i]>0.26: _mark(c,i,clampf(c.slip[i]*0.7,0.1,0.55))
var acc_mark:=0.0
func _process(dt):
	var u0=Time.get_ticks_usec(); _proc(dt); tq+=Time.get_ticks_usec()-u0
func _proc(dt):
	fpsl.visible=cfg.fps
	if cfg.fps: fpsl.text="%d fps   %d%%"%[Engine.get_frames_per_second(),int(_vps()[-1].scaling_3d_scale*100)]
	if state=="boot" or busy: return
	if not paused: atmos.step(dt)
	if state=="menu" and auto.has("menushot"): _menushot()
	if state=="menu": _menu(dt); snd.update(dt,[],atmos,true); return
	if state not in ["grid","race","done"]: return
	if Input.is_physical_key_pressed(KEY_ESCAPE) or _start():
		if not _esc and not ui.showing: pause(true)
		_esc=true
	else: _esc=false
	if paused: snd.update(dt,views,atmos,true); return
	if state=="grid":
		count-=dt; var n=int(ceil(count))
		for v in views: v.intro=maxf(0.0,count-3.0)
		if n!=lastc and n<=3 and n>0:
			lastc=n; snd.play("beep",0.8)
			for h in huds: h.big=str(n); h.bigt=1.0
	var f=Engine.get_physics_interpolation_fraction(); var nl=maxf(atmos.night,0.6 if atmos.storm>0.6 else 0.0)
	for i in cars.size():
		var c=cars[i]; var on=false; var nr=1e9
		for v in views:
			if v.car.world==c.world: on=true; nr=minf(nr,v.cam.global_position.distance_to(c.pos))
		vis[i].visible=on and nr<700.0
		if vis[i].visible: vis[i].sync(c,X0[i].interpolate_with(X1[i],f),atmos.night,atmos.wet,c.world.cfg.get("tint_s",Color(0.6,0.5,0.4)),nr<120.0)
	for v in views:
		var i=cars.find(v.car); v.shake_on=1.0 if cfg.shake else 0.0; v.update(dt,X0[i].interpolate_with(X1[i],f),atmos); v.car.world.light_lamps(v.cam.global_position-v.cam.global_transform.basis.z*25.0,nl); vis[i].body.visible=v.mode!=3 or v.intro>0 or v.fin>0; vis[i].blob.visible=true
	if views.size()==1: _probe(views[0].vis.global_position+Vector3.UP*0.9,views[0].car.world,0.12)
	snd.update(dt,views,atmos,false); _dynres(dt)
	if auto.has("shot"): _autoshot(dt)
	if auto.has("log"):
		if int(clock/20.0)!=_li: _li=int(clock/20.0); print("t=%d "%int(clock)," | ".join(order().map(func(c): return "%s L%d %s s=%d v=%d%s"%[c.name,c.lap,c.world.id,int(c.lapdist),int(c.speed*3.6)," FIN %.1f"%c.finish_time if c.finished else ""])))
		if state=="done" or clock>float(auto.log): print("END state=",state," res="); for r in ui.res: print("   ",r)
		if state=="done" or clock>float(auto.log): print("best ",best); get_tree().quit()
	var all=cars.all(func(c): return c.human<0 or c.finished)
	if all: endt+=dt
	if endt>5.5 and state!="done": _results()
var _esc:=false
func _start()->bool:
	for p in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(p,JOY_BUTTON_START): return true
	return false
func _input(ev):
	if ev is InputEventMouseButton and ev.pressed and inps.size()>0 and cfg.input=="mouse":
		if ev.button_index==MOUSE_BUTTON_WHEEL_UP: inps[0].wheel=1
		elif ev.button_index==MOUSE_BUTTON_WHEEL_DOWN: inps[0].wheel=-1
func pause(p:bool):
	_esc=true; ui.held="back" # swallow the key press that got us here
	paused=p; ui.showing=p; ui.stack=[]; ui.page="pause"; ui.sel=0; ui.an=0
	if p: snd.play("back")
	for v in vis: _freeze(v,p)
func _freeze(v,p):
	for n in v.find_children("*","GPUParticles3D",true,false): n.speed_scale=0.0 if p else 1.0
func _results():
	state="done"; var o=order(); var R=[["","DRIVER","CAR","TIME","BEST LAP","",2]]; var bl=1e9
	for c in o:
		for l in c.laps: bl=minf(bl,l)
	for i in o.size():
		var c=o[i]; var b=1e9
		for l in c.laps: b=minf(b,l)
		var tm=Hud.ft(c.finish_time) if c.finished else "+%d m"%int(o[0].total-c.total)
		if show_pos and i>0 and c.finished: tm="+%.3f"%(c.finish_time-o[0].finish_time)
		R.append([str(i+1),c.name,D.C[c.key].name,tm,Hud.ft(b) if b<1e8 else "--","FASTEST" if b==bl else "",1 if c.human>=0 else 0])
	if not show_pos:
		for i in o[0].laps.size(): R.append([str(i+1),"LAP %d"%(i+1),world_for(i).cfg.title,Hud.ft(o[0].laps[i]),"","",0])
	ui.res=R.slice(0,11); ui.stack=[]; ui.page="results"; ui.sel=0; ui.an=0; ui.showing=true; save()
func _dynres(dt:float):
	if not cfg.dyn or auto.has("shot"): return
	if RaceWorld.lite and state=="race" and clock<5.0: acc=0; accn=0; return # start-up hitches are not a reason to lower the resolution
	acc+=dt; accn+=1
	if acc<0.75: return
	var fps=accn/acc; acc=0; accn=0; var vps=_vps() if boxes.is_empty() else _vps().slice(1); var s=vps[0].scaling_3d_scale; var hz=minf(DisplayServer.screen_get_refresh_rate() if DisplayServer.screen_get_refresh_rate()>20 else 60.0,60.0)
	if fps<hz*0.90: cap=maxf(0.40,s-0.01); s=maxf(0.40,s-(0.10 if fps<hz*0.7 else 0.05)); stable=0
	else:
		stable+=0.75
		if stable>4.0 and s+0.03<=minf(cap,([0.72,0.86,0.95,1.0] if not RaceWorld.lite else [0.70,0.80,1.0,1.0])[cfg.quality]): s+=0.03; stable=1.0
	if stable>25.0 and not RaceWorld.lite: cap=minf(1.0,cap+0.05); stable=4.1
	for x in vps: x.scaling_3d_scale=s
# ---------------------------------------------------------------- ghost
func _gf(c:RCar)->String: return "user://ghost_%s_%s.dat"%[c.world.id,c.key]
func _load_ghost():
	if ghost: ghost.queue_free(); ghost=null
	var c=cars[0]; gdata={}
	if not FileAccess.file_exists(_gf(c)): return
	var f=FileAccess.open_compressed(_gf(c),FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	if not f: return
	gdata={"f":f.get_var()}; ghost=CarVis.make(c.key,0,worlds[c.world.id].bit,false,true); add_child(ghost); ghost.visible=false
func _save_ghost(c:RCar):
	var f=FileAccess.open_compressed(_gf(c),FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
	if f: f.store_var(grec)
func _ghost_tick():
	if set_.mode!="trial" or state!="race": return
	var c=cars[0]; var k=int(c.lap_time*15.0); var x=X1[0]
	while grec.size()<=k: grec.append([x.origin,x.basis.get_rotation_quaternion(),c.lapdist])
	if ghost and gdata.has("f"):
		var F=gdata.f; var t=c.lap_time*15.0; var i=int(t); ghost.visible=c.lapdist>4.0 and i+1<F.size()
		if i+1<F.size(): ghost.transform=Transform3D(Basis(F[i][1]),F[i][0]).interpolate_with(Transform3D(Basis(F[i+1][1]),F[i+1][0]),t-i)
		# time gap at the same place on the road
		var lo=0; var hi=F.size()-1
		while lo<hi:
			var m=(lo+hi)/2
			if F[m][2]<c.lapdist: lo=m+1
			else: hi=m
		huds[0].delta=c.lap_time-lo/15.0 if c.lapdist>5 else NAN
# ---------------------------------------------------------------- automated capture for testing
var _sh:=0.0; var _sn:=0
func _autoshot(dt):
	_sh+=dt; var L=auto.shot.split(",")
	if Engine.get_process_frames()%10==0: _dbg("clock %.2f state %s phys %d proc %d us/10f  loop %s"%[clock,state,tp,tq,RenderingServer.render_loop_enabled]); tp=0; tq=0
	if _sn>=L.size(): get_tree().quit(); return
	var rn=clock>=float(L[_sn])-float(auto.get("pre","0.35")); # skip 3D between captures
	if boxes.is_empty(): get_viewport().disable_3d=not rn
	else:
		for b in boxes: b.get_child(0).disable_3d=not rn
	for k in atmos.envs: atmos.envs[k].vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS if rn else SubViewport.UPDATE_DISABLED
	if clock>=float(L[_sn]):
		_sn+=1; var im=(get_tree().root if boxes.is_empty() else get_tree().root).get_texture().get_image(); im.save_png(auto.get("out","/tmp/x")+"_%d.png"%_sn); print("lights ",vis[cars.size()-1].heads.map(func(l): return [l.visible,l.light_energy,l.global_position,l.light_cull_mask])," car ",cars[-1].pos," night ",atmos.night); print("shot ",_sn," clock ",snappedf(clock,.1)," s=",int(cars[-1].lapdist)," v=",int(cars[-1].speed*3.6)," lap ",cars[-1].lap)

var _mk:=0; var _li:=-1
func _menushot(): # page list like main,setup,garage1; captures each
	var L=auto.menushot.split(","); _mk+=1
	if _mk%5==1:
		if _mk/5>=L.size(): get_tree().quit(); return
		ui.page=L[_mk/5]; ui.an=1.0; ui.sel=1; mt=float(auto.get("mt","0"))+_mk*0.3; if ui.page=="results": ui.res=[["","DRIVER","CAR","TIME","BEST LAP","",2],["1","YOU","JESKO","5:12.333","1:41.222","FASTEST",1]]
	if _mk%5==0: get_viewport().get_texture().get_image().save_png(auto.out+"_%d.png"%(_mk/5)); print("menu ",L[_mk/5-1])
