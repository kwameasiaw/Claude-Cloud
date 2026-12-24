class_name Snd extends Node
## engine banks, tyres, weather, impacts, music
const RP=[1200.0,2600.0,4400.0,6400.0,8600.0]; const KIND={"jesko":"v8","huracan":"v10","porsche":"f6","f80":"v6","chiron":"w16"}
static var c:={}
static func s(n:String,loop:=false)->AudioStream:
	if c.has(n): return c[n]
	var p="res://assets/audio/"+n; var x=load(p+(".ogg" if ResourceLoader.exists(p+".ogg") else ".wav"))
	if loop:
		if x is AudioStreamWAV: x.loop_mode=AudioStreamWAV.LOOP_FORWARD; x.loop_begin=0; x.loop_end=int(x.get_length()*x.mix_rate)
		else: x.loop=true
	c[n]=x; return x
var music:AudioStreamPlayer; var mname:=""; var amb:={}; var cars:=[]; var one:=[]; var rev:AudioEffectReverb
func _ready():
	AudioServer.bus_count=12 # all at once: add_bus() reorders the buses in browsers and cuts Master off from the speakers
	var nb=0
	for b in ["Music","SFX","Engine"]: nb+=1; var i=nb; AudioServer.set_bus_name(i,b); AudioServer.set_bus_send(i,"Master" if b!="Engine" else "SFX")
	rev=AudioEffectReverb.new(); rev.room_size=0.72; rev.damping=0.35; rev.wet=0.0; rev.dry=1.0; rev.spread=1.0; AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"),rev); var lim=AudioEffectHardLimiter.new(); lim.ceiling_db=-0.6; AudioServer.add_bus_effect(0,lim)
	for i in 8:
		var k=4+i; AudioServer.set_bus_name(k,"Pan%d"%i); AudioServer.set_bus_send(k,"Engine"); AudioServer.add_bus_effect(k,AudioEffectPanner.new())
	music=AudioStreamPlayer.new(); music.bus="Music"; add_child(music)
	for n in ["wind","rain","tunnel"]: amb[n]=_pl(n,"SFX")
	for i in 10: var p=AudioStreamPlayer.new(); p.bus="SFX"; add_child(p); one.append(p)
func _pl(n:String,bus:String)->AudioStreamPlayer: var p=AudioStreamPlayer.new(); p.stream=s(n,true); p.bus=bus; p.volume_db=-80; add_child(p); return p
func vol(bus:String,v:float): var i=AudioServer.get_bus_index(bus); AudioServer.set_bus_volume_db(i,linear_to_db(maxf(v,0.0001))); AudioServer.set_bus_mute(i,v<=0.001)
func play(n:String,g:=1.0,pitch:=1.0):
	for p in one: if not p.playing: p.stream=s(n); p.volume_db=linear_to_db(maxf(g,0.001)); p.pitch_scale=pitch; p.play(); return
func song(n:String):
	if n==mname: return
	mname=n; if n=="": music.stop(); return
	music.stream=s(n,true); music.volume_db=-20; music.play(); create_tween().tween_property(music,"volume_db",0.0,1.5)
func clear():
	for k in cars: for p in k.all: p.queue_free()
	cars=[]; for a in amb.values(): a.stop()
func add_car(car:RCar,player:bool,i:int):
	var bus="Pan%d"%(i%8); var e={"car":car,"pl":player,"on":[],"off":[],"all":[],"pan":AudioServer.get_bus_effect(AudioServer.get_bus_index(bus),0),"last":0.0,"rpm":900.0,"thr":0.0,"hit":0.0,"sh":0.0,"tb":0.0}; var kd=KIND[car.key]
	for r in (5 if player else 3): var ri=r if player else r*2; e.on.append(_pl("%s_%d_1"%[kd,ri],bus)); e.off.append(_pl("%s_%d_0"%[kd,ri],bus) if player else null)
	if player: for n in ["squeal","gravel","scrape","roll","turbo"]: e[n]=_pl(n,bus)
	for k in e: if e[k] is AudioStreamPlayer: e.all.append(e[k])
	e.all.append_array(e.on); for x in e.off: if x: e.all.append(x)
	cars.append(e)
func _mix(p:AudioStreamPlayer,g:float,pitch:=1.0):
	if g<0.004:
		if p.playing: p.stop()
		return
	p.volume_db=linear_to_db(g); p.pitch_scale=clampf(pitch,0.15,4.0); if not p.playing: p.play(randf()*p.stream.get_length())
func update(dt:float,views:Array,at:Atmos,paused:bool):
	if paused: 
		for e in cars: for p in e.all: p.stop()
		for a in amb.values(): a.stop()
		return
	var inside=0.0
	for v in views: var c=v.car; if absf(c.lapdist)<88 or c.lapdist>c.world.length-88: inside=1.0
	rev.wet=lerpf(rev.wet,0.42*inside,1.0-exp(-dt*7.0)); var nv=views.size(); if nv==0: return
	_mix(amb.tunnel,inside*0.35); var sp=views[0].car.speed; _mix(amb.wind,clampf(sp/85.0,0,1)**2*0.75*(0.6 if inside>0 else 1.0)+at.storm*0.10,0.75+sp/110.0); _mix(amb.rain,at.rain*0.55*(1.0-inside*0.85))
	for e in cars:
		var c:RCar=e.car; var g=1.0; var dop=1.0; var pan=0.0
		if not e.pl:
			g=0.0
			for v in views:
				if v.car.world==c.world: var d=c.pos-v.cam.global_position; var l=maxf(d.length(),1.0); var q=clampf(7.0/(l+3.0),0,1)*(1.0-smoothstep(120.0,260.0,l)); if q>g: g=q; pan=(d/l).dot(v.cam.global_transform.basis.x)*0.8; dop=clampf(1.0-(c.vel-v.car.vel).dot(d/l)/343.0,0.75,1.3)
		elif nv>1: pan=-0.55 if e==cars[0] else 0.55; g=0.75
		e.pan.pan=pan; e.rpm=lerpf(e.rpm,c.rpm,1.0-exp(-dt*28.0)); e.thr=lerpf(e.thr,(c.thr if c.shift_t<=0 and c.gear>0 or c.locked else 0.0),1.0-exp(-dt*16.0)); var r=e.rpm; var n=e.on.size(); var rs=RP if n==5 else [RP[0],RP[2],RP[4]]
		for i in n:
			var lo=rs[i-1] if i>0 else 0.0; var hi=rs[i+1] if i<n-1 else 20000.0; var w=0.0
			if r<=rs[i]: w=clampf((r-lo)/(rs[i]-lo),0,1) if i>0 else 1.0
			else: w=clampf((hi-r)/(hi-rs[i]),0,1) if i<n-1 else 1.0
			w=sqrt(w); var a=g*w*(0.55+0.45*r/c.red); var jit=1.0; if c.limiter and c.thr>0.5: jit=0.55+0.45*signf(sin(at.t*110.0))
			_mix(e.on[i],a*(0.18+0.95*e.thr)*jit*0.9,r/rs[i]*dop); if e.off[i]: _mix(e.off[i],a*(1.0-e.thr)*0.62,r/rs[i]*dop)
		if e.pl:
			var sl=maxf(maxf(c.slip[2],c.slip[3]),maxf(c.slip[0],c.slip[1])); _mix(e.squeal,g*clampf((sl-0.10)*1.5,0,0.65)*(1.0-c.wet*0.75)*clampf(c.speed/8.0,0,1)*float(c.offroad<0.5),0.82+clampf(c.speed/120.0,0,0.35)); _mix(e.gravel,g*c.offroad*clampf(c.speed/25.0,0,1)*0.8,0.8+c.speed/90.0); _mix(e.scrape,g*c.scrape*0.6*float(c.speed>2.0),0.8+c.speed/100.0); _mix(e.roll,g*clampf(c.speed/70.0,0,1)*(0.35+0.4*c.wet),0.7+c.speed/80.0)
			if c.key!="huracan":
				_mix(e.turbo,g*c.turbo*clampf(r/c.red,0,1)*0.13,0.55+0.75*c.turbo*r/c.red); if e.tb-c.turbo>0.0 and c.thr<0.2 and c.turbo>0.45 and e.last<=0.0: play("bov",0.35*g*c.turbo,randf_range(0.9,1.1)); e.last=1.2
				e.tb=c.turbo; e.last=maxf(0,e.last-dt)
			else: _mix(e.turbo,0.0)
			if c.shift_t>e.sh: play("shift",0.4*g,randf_range(0.92,1.08))
			e.sh=c.shift_t
			if c.hit>e.hit+0.12: play("crash%d"%(randi()%3),clampf(c.hit,0.15,1.0)*g,randf_range(0.85,1.15))
			e.hit=c.hit
