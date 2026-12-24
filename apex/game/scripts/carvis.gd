class_name CarVis extends Node3D
## Visual car: materials, wheels, lights, tyre smoke, spray, sparks
var key:String; var w:=[]; var cal:=[]; var body:Node3D; var tail:StandardMaterial3D; var drl:StandardMaterial3D; var heads:=[]; var brakeL:OmniLight3D; var paintm:ShaderMaterial; var smoke:GPUParticles3D; var spray:GPUParticles3D; var sparks:GPUParticles3D; var flame:GPUParticles3D; var bit:=1; var blob:MeshInstance3D; var ghost:=false; var wy:=0.345; var wyr:=0.36; var _sm:=[]
var glassm:ShaderMaterial; var tyrem:=[]; var discm:ShaderMaterial; var _heat:=0.0; var _dw:=""
const ROOF={"jesko":1.21,"huracan":1.16,"porsche":1.30,"f80":1.138,"chiron":1.212}
static var shared:={}
static func std(k:String,al:Color,me:float,ro:float,ex:={})->StandardMaterial3D:
	if shared.has(k): return shared[k]
	var m=StandardMaterial3D.new(); m.albedo_color=al; m.metallic=me; m.roughness=ro; for x in ex: m.set(x,ex[x])
	shared[k]=m; return m
static func make(k:String,paint_i:=0,b:=1,player:=true,is_ghost:=false)->CarVis:
	var v=CarVis.new(); v.key=k; v.ghost=is_ghost; var sp=D.C[k]; var g=load("res://assets/cars/%s.glb"%k).instantiate(); v.add_child(g); v.body=g.find_child("body",true,false); v.wy=sp.rf; v.wyr=sp.rr
	for n in ["FL","FR","RL","RR"]: v.w.append(g.find_child("wheel_"+n,true,false)); v.cal.append(g.find_child("cal_"+n,true,false))
	v.paintm=RaceWorld.smat("paint"); v.set_paint(paint_i)
	v.tail=StandardMaterial3D.new(); v.tail.albedo_color=Color(0.25,0.0,0.0); v.tail.emission_enabled=true; v.tail.emission=Color(1.0,0.006,0.002); v.tail.roughness=0.2; v.tail.emission_energy_multiplier=0.28; v.drl=StandardMaterial3D.new(); v.drl.albedo_color=Color(0.9,0.95,1); v.drl.emission_enabled=true; v.drl.emission=Color(0.85,0.93,1.0); v.drl.emission_energy_multiplier=3.0
	var p2=v.paintm.duplicate(); if k=="chiron": p2.set_shader_parameter("paint",Color("0a1230")); p2.set_shader_parameter("pearl",Color("2a4a9a"))
	v.glassm=RaceWorld.smat("glass",{"roof":ROOF[k],"trim":sp.cal if k!="huracan" else Color(0.10,0.30,0.06),"helmet":[Color(0.92,0.92,0.94),Color(0.95,0.75,0.05),Color(0.75,0.05,0.05),Color(0.05,0.18,0.55),Color(0.03,0.03,0.035)][(paint_i*3+D.CARS.find(k))%5]}); v.tyrem=[RaceWorld.smat("tyre",{"radius":sp.rf}),RaceWorld.smat("tyre",{"radius":sp.rr})]; v.discm=RaceWorld.smat("disc")
	v.set_meta("p2",p2); var cm=RaceWorld.smat("carbon"); var gm=RaceWorld.smat("ghost") if is_ghost else null; var calm=StandardMaterial3D.new(); calm.albedo_color=sp.cal; calm.roughness=0.3; calm.clearcoat_enabled=true; calm.metallic=0.2
	for mi in g.find_children("*","MeshInstance3D",true,false):
		for i in mi.mesh.get_surface_count():
			var om=mi.mesh.surface_get_material(i); var nm=om.resource_name if om else ""; var m:Material
			match nm:
				"paint": m=v.paintm
				"paint2": m=p2
				"carbon": m=cm
				"mesh": m=RaceWorld.smat("mesh")
				"tail": m=v.tail
				"drl": m=v.drl
				"caliper": m=calm
				"black": m=std("black",Color(0.012,0.012,0.013),0.0,0.22,{"clearcoat_enabled":true})
				"dark": m=std("dark",Color(0.015,0.015,0.016),0.0,0.75)
				"glass": m=v.glassm
				"lens": m=std("lens",Color(0.02,0.025,0.03,0.10),0.0,0.015,{"transparency":1,"metallic_specular":0.9})
				"lampin": m=_lampin(mi.mesh,i,k)
				"tailglass": m=std("tailglass",Color(0.10,0.004,0.004),0.0,0.05,{"clearcoat_enabled":true})
				"metal": m=std("metal",Color(0.62,0.62,0.64),1.0,0.28)
				"accent": m=std("accent",Color(0.75,0.02,0.02),0.1,0.3,{"clearcoat_enabled":true})
				"tyre": m=v.tyrem[0 if String(mi.name).contains("_F") else 1]
				"rim": m=std("rim",Color(0.52,0.53,0.55),1.0,0.24)
				"rim2": m=std("rim2",Color(0.035,0.035,0.038),0.8,0.30,{"clearcoat_enabled":true})
				"disc": m=v.discm
				"plate": m=_plate(mi.mesh,i,k)
				"seam": m=v.seam()
				"badge": m=std("badge",Color(0.85,0.70,0.15),0.6,0.3)
				"bronze": m=std("bronze",Color(0.45,0.30,0.16),1.0,0.32)
				_: m=std("dark",Color(0.015,0.015,0.016),0.0,0.75)
			if RaceWorld.lite and not gm and nm in ["paint","paint2","carbon","black","tailglass","accent"] and m.next_pass==null: m.next_pass=coat(0.55 if nm=="carbon" else 1.0)
			mi.set_surface_override_material(i,gm if gm else m)
		mi.lod_bias=6.0 if player else 1.6
		if gm: mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not is_ghost:
		v.blob=MeshInstance3D.new(); var q=PlaneMesh.new(); q.size=Vector2(2.9,5.6); v.blob.mesh=q; v.blob.material_override=RaceWorld.smat("blob"); v.blob.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.blob.position.y=0.022; v.add_child(v.blob); v._lights(player); v._fx()
	v.set_bit(b); return v
func set_paint(i:int):
	var sp=D.C[key]; var p=D.PAINTS[i%D.PAINTS.size()]; paintm.set_shader_parameter("paint",sp.paint if p[1]==null else Color(p[1])); paintm.set_shader_parameter("pearl",sp.pearl if p[2]==null else Color(p[2]))
	_seamc=(sp.paint if p[1]==null else Color(p[1]))*0.52; _seamc.a=1.0
	if _seam: _seam.albedo_color=_seamc
	var white=(i%D.PAINTS.size()==0 and key=="jesko") or p[0]=="Bianco"; paintm.set_shader_parameter("metallic",0.12 if white else (0.25 if p[0]=="Nardo" else 0.55))
func _lights(player:bool):
	for sx in ([-0.62,0.62] if player else [0.0]):
		var l=SpotLight3D.new(); l.position=Vector3(sx,0.66,-2.15); l.rotation=Vector3(deg_to_rad(-5.0),deg_to_rad(-sx*4.0),0); l.spot_range=110 if player else 55; l.spot_angle=52 if player else 48; l.spot_angle_attenuation=4.5; l.spot_attenuation=0.75; l.light_color=Color(0.90,0.95,1.0); l.light_energy=60; l.shadow_enabled=player and sx<0; l.visible=false; l.light_volumetric_fog_energy=0.6; l.shadow_bias=0.05; add_child(l); heads.append(l)
	brakeL=OmniLight3D.new(); brakeL.position=Vector3(0,0.6,3.0); brakeL.omni_range=4.2; brakeL.layers=bit; brakeL.light_color=Color(1,0.05,0.02); brakeL.visible=false; add_child(brakeL)
## shut lines: a dark shade of the body colour, not black, so thin gaps stay calm at a distance
var _seam:StandardMaterial3D
func seam()->Material:
	if _seam==null: _seam=StandardMaterial3D.new(); _seam.roughness=0.7; _seam.metallic_specular=0.1; _seam.albedo_color=_seamc
	return _seam
var _seamc:=Color(0.02,0.02,0.02)
static func coat(a:float)->Material:
	var k="coat%d"%int(a*100); if not shared.has(k): shared[k]=RaceWorld.smat("coat",{"amount":a})
	return shared[k]
static func puff()->Texture2D:
	if shared.has("puff"): return shared["puff"]
	var im=Image.create(128,128,true,Image.FORMAT_RGBA8); var n=FastNoiseLite.new(); n.frequency=0.022; n.fractal_octaves=4; n.seed=4
	for y in 128:
		for x in 128: var d=Vector2(x-63.5,y-63.5).length()/63.5; var a=clampf(1.0-d,0,1); a=smoothstep(0.0,0.75,a)*clampf(0.62+n.get_noise_2d(x,y)*0.9,0,1); im.set_pixel(x,y,Color(1,1,1,a))
	im.generate_mipmaps(); shared["puff"]=ImageTexture.create_from_image(im); return shared["puff"]
static func _lampin(mesh:Mesh,i:int,k:String)->Material:
	var vs=mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]; var lo=Vector3(9,9,9); var hi=-lo
	for p in vs: var a=Vector3(absf(p.x),p.y,p.z); lo=lo.min(a); hi=hi.max(a)
	return RaceWorld.smat("lamp",{"lo":lo,"hi":hi,"count":{"porsche":1.0,"huracan":2.0,"jesko":3.0,"chiron":4.0}.get(k,2.0)})
static func _plate(mesh:Mesh,i:int,k:String)->Material:
	var b=AABB(); var vs=mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]; b.position=vs[0]
	for p in vs: b=b.expand(p)
	return RaceWorld.smat("plate",{"tex":RaceWorld.tex("tex/plates"),"box":Vector4(b.position.x,b.position.y,b.size.x,b.size.y),"row":float(["huracan","jesko","porsche","f80","chiron"].find(k))})
func _ps(amount:int,life:float,p:Vector3,ext:Vector3,dir:Vector3,v0:float,v1:float,spread:float,grav:Vector3,s0:float,s1:float,grow:float,al:float,mat:Material,sz:Vector2)->GPUParticles3D:
	var g=GPUParticles3D.new(); g.amount=amount; g.lifetime=life; g.position=p; g.emitting=false; g.local_coords=false; g.fixed_fps=0; g.interpolate=false; g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m=ParticleProcessMaterial.new(); m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents=ext; m.direction=dir; m.spread=spread; m.initial_velocity_min=v0; m.initial_velocity_max=v1; m.gravity=grav; m.scale_min=s0; m.scale_max=s1; m.damping_min=0.6; m.damping_max=1.6; m.angle_min=-180; m.angle_max=180; m.inherit_velocity_ratio=0.35
	var c=CurveTexture.new(); var cv=Curve.new(); cv.max_value=maxf(grow,1.0); cv.add_point(Vector2(0,1)); cv.add_point(Vector2(1,grow)); c.curve=cv; m.scale_curve=c; var gt=GradientTexture1D.new(); var gr=Gradient.new(); gr.offsets=[0.0,0.12,1.0]; gr.colors=[Color(1,1,1,0),Color(1,1,1,al),Color(1,1,1,0)]; gt.gradient=gr; m.color_ramp=gt; g.process_material=m; var q=QuadMesh.new(); q.size=sz; q.material=mat; g.draw_pass_1=q; g.visibility_aabb=AABB(Vector3(-30,-5,-30),Vector3(60,20,60)); add_child(g); return g
func _fx():
	var sm=StandardMaterial3D.new(); sm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_texture=puff(); sm.vertex_color_use_as_albedo=true; sm.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; sm.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX; sm.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT_WRAP; sm.roughness=1.0; sm.metallic_specular=0; sm.proximity_fade_enabled=true; sm.proximity_fade_distance=0.5; sm.albedo_color=Color(0.86,0.86,0.88); sm.disable_receive_shadows=true; _sm=[sm]
	smoke=_ps(56,1.5,Vector3(0,0.18,1.45),Vector3(0.85,0.05,0.2),Vector3(0,0.5,1),0.6,2.4,40,Vector3(0,0.9,0),0.5,0.9,4.2,0.42,sm,Vector2(1,1)); var wm=sm.duplicate(); wm.albedo_color=Color(0.72,0.76,0.80); _sm.append(wm)
	spray=_ps(90,0.85,Vector3(0,0.22,1.7),Vector3(0.9,0.05,0.2),Vector3(0,0.55,1),2.0,6.0,22,Vector3(0,-1.6,0),0.45,0.9,4.0,0.30,wm,Vector2(1,1))
	var km=StandardMaterial3D.new(); km.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; km.albedo_color=Color(1.0,0.62,0.25); km.emission_enabled=true; km.emission=Color(1.0,0.5,0.15); km.emission_energy_multiplier=9.0; km.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y; km.vertex_color_use_as_albedo=true
	sparks=_ps(40,0.6,Vector3(1.0,0.45,0),Vector3(0.05,0.15,1.6),Vector3(0,0.6,1),3.0,11.0,45,Vector3(0,-9.8,0),0.5,1.0,0.3,1.0,km,Vector2(0.022,0.16)); sparks.process_material.particle_flag_align_y=true; km.billboard_mode=BaseMaterial3D.BILLBOARD_DISABLED
	var fm=StandardMaterial3D.new(); fm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; fm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; fm.blend_mode=BaseMaterial3D.BLEND_MODE_ADD; fm.albedo_texture=puff(); fm.vertex_color_use_as_albedo=true; fm.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; fm.albedo_color=Color(2.4,1.2,0.6)*2.0
	flame=_ps(10,0.10,Vector3(0,0.42,2.35),Vector3(0.22,0.03,0.02),Vector3(0,0,1),2.0,5.0,8,Vector3.ZERO,0.10,0.24,0.4,0.9,fm,Vector2(1,1)); flame.process_material.inherit_velocity_ratio=1.0
## Moving a car to another world's render layer. Godot never unlinks a mesh from a light if either one's layer changes while
## they touch, and crashes later when that light is freed. Hiding first makes it unlink properly; keep this order.
func set_bit(b:int):
	var vis_=visible; visible=false
	bit=b
	for n in find_children("*","GeometryInstance3D",true,false): n.layers=b
	for l in heads: l.layers=b; l.light_cull_mask=b; l.shadow_caster_mask=b
	if brakeL: brakeL.layers=b; brakeL.light_cull_mask=b
	for p in [smoke,spray,sparks,flame]: if p: p.layers=b
	visible=vis_
func sync(c:RCar,x:Transform3D,night:float,wet:float,light:Color,near:bool):
	transform=x; var rb=Basis(Vector3.RIGHT,c.pitch)*Basis(Vector3.BACK,-c.roll); body.transform=Transform3D(rb,Vector3(0,c.heave+randf_range(-1,1)*0.006*c.bump*clampf(c.speed*0.05,0,1),0))
	for i in 4:
		var st=c.delta if i<2 else 0.0; var B=Basis(Vector3.UP,st); var o=w[i].position; w[i].transform=Transform3D(B*Basis(Vector3.RIGHT,-c.roll_a[i]),o); cal[i].transform=Transform3D(B,cal[i].position)
	var on=night>0.12 or wet>0.6; var bk=c.brk>0.05 and c.gear>0 or c.locked; tail.emission_energy_multiplier=(3.4 if bk else (0.9 if on else 0.28)); drl.emission_energy_multiplier=lerpf(1.1,7.0,night)
	var sn=clampf(absf(c.vx)/28.0,0,1); _heat=clampf(_heat+(c.brk*clampf(c.speed/50.0,0,1)*0.030-0.006-_heat*0.004),0,1)
	if near: tyrem[0].set_shader_parameter("spin",sn); tyrem[1].set_shader_parameter("spin",sn); discm.set_shader_parameter("spin",sn); discm.set_shader_parameter("heat",_heat)
	if _dw!=c.world.id: # road film picks up the colour of the place
		_dw=c.world.id
		for pm in [paintm,get_meta("p2")]: pm.set_shader_parameter("dirt",0.30+0.55*float(c.world.cfg.dust)); pm.set_shader_parameter("dirt_col",light)
	for l in heads: l.visible=on and near; l.light_energy=lerpf(18.0,110.0,night)
	brakeL.visible=near and on; brakeL.light_energy=0.35*(2.6 if bk else 0.7)
	for m in _sm: m.emission_enabled=false
	var sl=maxf(maxf(c.slip[2],c.slip[3]),maxf(c.slip[0],c.slip[1])*0.7); smoke.emitting=near and c.speed>1.0 and (sl>0.22 and c.wet<0.35 or c.offroad>0.2 and c.speed>9.0); _sm[0].albedo_color=(Color(0.86,0.86,0.88) if c.offroad<0.2 else light); smoke.amount_ratio=clampf(sl*1.2+c.offroad,0.15,1.0)
	_sm[1].albedo_color.a=lerpf(0.8,0.30,night)
	spray.emitting=near and c.wet>0.15 and c.speed>9.0; spray.amount_ratio=clampf(c.wet*c.speed/55.0,0.05,1.0); sparks.emitting=near and (c.scrape>0.3 and c.speed>8.0 or c.hit>0.35); sparks.position.x=absf(sparks.position.x)*(c.hit_side if c.hit_side!=0 else 1.0); flame.emitting=near and (c.shift_t>0.02 and c.rpm>c.red*0.72 and c.thr>0.5 or c.limiter and c.thr>0.9 and randf()<0.3)
