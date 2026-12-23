class_name RaceWorld extends Node3D
## One destination. Everything lives on render layer `bit`, so two worlds can occupy the same space.
var id:String; var cfg:Dictionary; var bit:=1; var n:=0; var step:=2.0; var length:=0.0; var sea=null
var P:=PackedVector3Array(); var T:=PackedVector3Array(); var R:=PackedVector3Array()
var bank:=PackedFloat32Array(); var wd:=PackedFloat32Array(); var bl:=PackedFloat32Array(); var br:=PackedFloat32Array(); var ln:=PackedFloat32Array(); var kl:=PackedFloat32Array(); var kk:=PackedFloat32Array(); var gr:=PackedFloat32Array()
var hb:PackedByteArray; var hsize:=2048; var HR:=900.0; var HB:=-60.0; const HALF:=2048.0
var lamps:=PackedVector3Array(); var mats:=[]; var next_label:Label3D; var portal_mat:ShaderMaterial; var q:=1.0
## racing line ribbon, coloured by where the car must brake
var guide:MeshInstance3D
func make_guide(prof:PackedFloat32Array):
	if guide: guide.queue_free()
	var v=PackedVector3Array(); var no=PackedVector3Array(); var col=PackedColorArray(); var ix=PackedInt32Array(); var uv=PackedVector2Array()
	for c in n:
		var d=prof[(c+4)%n]-prof[c]; var g=clampf(0.5+d*0.22,0,1); var k=Color(1.0,0.08,0.05).lerp(Color(1.0,0.75,0.05),clampf(g*2,0,1)).lerp(Color(0.05,0.95,0.45),clampf(g*2-1,0,1)); if prof[c]>70 and d>-1: k=Color(0.05,0.95,0.45)
		for e in [-0.28,0.28]: v.append(rp(c,ln[c]+e,0.03)); no.append(Vector3.UP); col.append(k); uv.append(Vector2(e,c*step))
	for c in n-1: var o=c*2; ix.append_array([o,o+2,o+1,o+1,o+2,o+3])
	guide=_mi(mesh(v,no,uv,col,ix),smat("guide"),false)
static var tex_cache:={}
static func tex(p:String)->Texture2D:
	if not tex_cache.has(p): tex_cache[p]=load("res://assets/"+p+".webp")
	return tex_cache[p]
static func smat(sh:String,pr:={})->ShaderMaterial:
	var m=ShaderMaterial.new(); m.shader=load("res://shaders/"+sh+".gdshader"); for k in pr: m.set_shader_parameter(k,pr[k])
	return m
func load_track(_id:String):
	id=_id; cfg=D.W[id]; var j=JSON.parse_string(FileAccess.get_file_as_string("res://assets/worlds/"+id+".json")); n=int(j.n); step=j.step; length=n*step; sea=j.sea; set_meta("j",j)
	var a=FileAccess.get_file_as_bytes("res://assets/worlds/"+id+"_t.bin").to_float32_array()
	for i in n:
		var o=i*10; P.append(Vector3(a[o],a[o+1],a[o+2])); bank.append(a[o+3]); wd.append(a[o+4]); bl.append(a[o+5]); br.append(a[o+6]); ln.append(a[o+7]); kl.append(a[o+8]); kk.append(a[o+9])
	for i in n:
		var d=P[(i+1)%n]-P[(i-1+n)%n]; gr.append(d.y/(2.0*step)); d.y=0; d=d.normalized(); T.append(d); R.append(Vector3(-d.z,0,d.x))
	hb=FileAccess.get_file_as_bytes("res://assets/worlds/"+id+"_h.bin").decompress_dynamic(-1,FileAccess.COMPRESSION_GZIP)
func th(x:float,z:float)->float:
	var u=clampf((x+HALF)/2.0,0,2046.99); var v=clampf((z+HALF)/2.0,0,2046.99); var i=int(u); var k=int(v); u-=i; v-=k; var o=(k*2048+i)*2
	var h0=lerpf(hb.decode_u16(o),hb.decode_u16(o+2),u); var h1=lerpf(hb.decode_u16(o+4096),hb.decode_u16(o+4098),u); return lerpf(h0,h1,v)/65535.0*HR+HB
## nearest sample index near a hint. returns float s-index
func locate(p:Vector3,hint:int)->int:
	var b=hint; var bd=1e18
	for it in 60:
		var c=posmod(b,n); var d=(P[c].x-p.x)*(P[c].x-p.x)+(P[c].z-p.z)*(P[c].z-p.z); var f=(p.x-P[c].x)*T[c].x+(p.z-P[c].z)*T[c].z
		if absf(f)<step*0.75 or d>=bd: return c
		bd=d; b=c+int(signf(f)*maxf(1.0,floorf(absf(f)/step*0.8)))
	return posmod(b,n)
func locate_full(p:Vector3)->int:
	var b=0; var bd=1e18
	for i in range(0,n,4):
		var d=(P[i]-p).length_squared()
		if d<bd: bd=d; b=i
	return locate(p,b)
## world transform on the road at distance s (m), lateral lat
func at(s:float,lat:float,up:=0.0)->Transform3D:
	var f=fposmod(s/step,float(n)); var i=int(f)%n; var j=(i+1)%n; f-=floorf(f); var t=T[i].lerp(T[j],f).normalized(); var r=Vector3(-t.z,0,t.x); var b=lerpf(bank[i],bank[j],f); var g=lerpf(gr[i],gr[j],f)
	var p=P[i].lerp(P[j],f)+r*lat; p.y+=lat*b; var fw=Vector3(t.x,g,t.z).normalized(); var rt=Vector3(r.x,b,r.z).normalized(); var u=rt.cross(fw).normalized(); return Transform3D(Basis(rt,u,-fw).orthonormalized(),p+u*up)
func _mi(m:Mesh,mat:Material,shadow:=true,rng:=0.0)->MeshInstance3D:
	var x=MeshInstance3D.new(); x.mesh=m; x.material_override=mat; x.layers=bit; x.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if rng>0: x.visibility_range_end=rng
	x.gi_mode=GeometryInstance3D.GI_MODE_DISABLED; add_child(x); return x
static func mesh(v:PackedVector3Array,no:PackedVector3Array,uv:PackedVector2Array,col:PackedColorArray,ix:PackedInt32Array)->ArrayMesh:
	var a=[]; a.resize(Mesh.ARRAY_MAX); a[0]=v; a[1]=no; if col.size()>0: a[3]=col
	if uv.size()>0: a[4]=uv
	a[12]=ix; var m=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); return m
func ground_mat(sh:String,extra:={})->ShaderMaterial:
	var c=cfg; var p={"splat":tex("worlds/"+id+"_s"),"scales":c.scales,"tint_a":c.tint_a,"tint_b":c.tint_b,"tint_r":c.tint_r,"tint_s":c.get("tint_s",Color(1,1,1)),"ripple":1.0 if id=="desert" else 0.0,"sea":float(sea) if sea!=null else -1000.0,"lava_glow":c.get("lava",0.0),"sparkle":1.0 if id=="alps" else 0.0}
	for k in [["a","ta"],["b","tb"],["r","tr"],["s","ts"]]: p[k[0]+"_a"]=tex("tex/"+c[k[1]]+"_a"); p[k[0]+"_n"]=tex("tex/"+c[k[1]]+"_n")
	p.merge(extra); return smat(sh,p)
func build(quality:float):
	q=quality; for f in steps(): f.call()
func steps()->Array: return [_terrain,_far,_road,_barriers,_gate,_objects,_grass,_lamps,_signs,_sea]
func _sea():
	if sea!=null:
		var pm=PlaneMesh.new(); pm.size=Vector2(36000,36000); pm.subdivide_width=8; pm.subdivide_depth=8; var w=_mi(pm,smat("water",{"deep":cfg.get("deep",Color(0,0.05,0.08)),"shallow":cfg.get("shallow",Color(0,0.2,0.2)),"amp":0.45 if id=="sakura" else 1.0}),false); w.position.y=sea
func _terrain():
	var img=Image.create_from_data(2048,2048,false,Image.FORMAT_RG8,hb); var mat=ground_mat("terrain",{"height":ImageTexture.create_from_image(img),"nmap":tex("worlds/"+id+"_n")}); mats.append(mat)
	var lods=[]; 
	for st in [2,4,8,16]:
		var c=256/st; var v=PackedVector3Array(); var no=PackedVector3Array(); var ix=PackedInt32Array()
		for z in range(-1,c+2):
			for x in range(-1,c+2): var sk=x<0 or z<0 or x>c or z>c; v.append(Vector3(clampi(x,0,c)*st-128,-7.0*st/2 if sk else 0.0,clampi(z,0,c)*st-128)); no.append(Vector3.UP)
		var w=c+3
		for z in w-1:
			for x in w-1: var o=z*w+x; ix.append_array([o,o+1,o+w,o+1,o+w+1,o+w])
		lods.append(mesh(v,no,PackedVector2Array(),PackedColorArray(),ix))
	var rg=[0.0,340.0*q,720.0*q,1500.0*q,0.0]
	for tz in 16:
		for tx in 16:
			var lo=1e9; var hi=-1e9; var cx=tx*256-2048+128; var cz=tz*256-2048+128
			for a in range(-128,129,32):
				for b in range(-128,129,32): var h=th(cx+a,cz+b); lo=minf(lo,h); hi=maxf(hi,h)
			for l in 4:
				var m=_mi(lods[l],mat,l<2); m.position=Vector3(cx,0,cz); m.custom_aabb=AABB(Vector3(-128,lo-12,-128),Vector3(256,hi-lo+30,256)); m.visibility_range_begin=rg[l]; m.visibility_range_end=rg[l+1]
func _far():
	var j=get_meta("j"); var M=int(j.far_n); var fc=float(j.far_cell); var h=FileAccess.get_file_as_bytes("res://assets/worlds/"+id+"_f.bin").decompress_dynamic(-1,FileAccess.COMPRESSION_GZIP).to_float32_array(); var v=PackedVector3Array(); var no=PackedVector3Array(); var ix=PackedInt32Array(); v.resize(M*M); no.resize(M*M)
	for z in M:
		for x in M:
			var o=z*M+x; v[o]=Vector3((x-M/2.0+0.5)*fc,h[o],(z-M/2.0+0.5)*fc); var a=h[o-1] if x>0 else h[o]; var b=h[o+1] if x<M-1 else h[o]; var c=h[o-M] if z>0 else h[o]; var d=h[o+M] if z<M-1 else h[o]; no[o]=Vector3(a-b,2*fc,c-d).normalized()
	for z in M-1:
		for x in M-1:
			var o=z*M+x
			if absf(v[o].x+fc*0.5)<HALF-120 and absf(v[o].z+fc*0.5)<HALF-120: continue
			ix.append_array([o,o+1,o+M,o+1,o+M+1,o+M])
	_mi(mesh(v,no,PackedVector2Array(),PackedColorArray(),ix),smat("far",{"low":cfg.far_low,"rock":cfg.far_rock,"snowline":cfg.snow,"sea":float(sea) if sea!=null else -1000.0,"noise2":tex("tex/noise"),"r_n":tex("tex/rock_n")}),false)
func _strip(i0:int,i1:int,lats:Callable,uvm:Callable)->ArrayMesh:
	var v=PackedVector3Array(); var uv=PackedVector2Array(); var no=PackedVector3Array(); var col=PackedColorArray(); var ix=PackedInt32Array(); var w=0
	for i in range(i0,i1+1):
		var c=posmod(i,n); var L:Array=lats.call(c); w=L.size(); var pc=Color(ln[c]/20.0+0.5,wd[c]/40.0,0,1)
		for e in L: v.append(e); no.append(Vector3.ZERO); col.append(pc)
		uv.append_array(uvm.call(c,i))
	for a in i1-i0:
		for b in w-1: var o=a*w+b; ix.append_array([o,o+w,o+1,o+1,o+w,o+w+1])
	for k in range(0,ix.size(),3):
		var fn=(v[ix[k+2]]-v[ix[k]]).cross(v[ix[k+1]]-v[ix[k]]); no[ix[k]]+=fn; no[ix[k+1]]+=fn; no[ix[k+2]]+=fn
	for k in no.size(): no[k]=no[k].normalized()
	return mesh(v,no,uv,col,ix)
func rp(c:int,lat:float,dy:=0.0)->Vector3: return Vector3(P[c].x+R[c].x*lat,P[c].y+lat*bank[c]+dy,P[c].z+R[c].z*lat)
func _road():
	var rm=smat("road",{"a_a":tex("tex/asphalt_a"),"a_n":tex("tex/asphalt_n"),"tint":cfg.road,"centre_col":cfg.centre,"centre_mode":2.0 if id in ["desert","tokyo"] else 1.0,"dust":cfg.dust,"dust_col":Color(0.72,0.52,0.32) if id=="desert" else Color(0.40,0.36,0.28),"track_len":length,"glow_lines":cfg.get("neon",0.0)}); mats.append(rm)
	var vm=ground_mat("verge"); mats.append(vm); var fr=[-1.0,-0.5,0.0,0.5,1.0]
	var i=0
	while i<n:
		var e=mini(i+64,n)
		_mi(_strip(i,e,func(c):
			var h=wd[c]*0.5; return fr.map(func(f): return rp(c,h*f)),
			func(c,k): var h=wd[c]*0.5; return PackedVector2Array(fr.map(func(f): return Vector2(h*f,k*step)))),rm,false)
		for sd in [-1.0,1.0]:
			_mi(_strip(i,e,func(c):
				var h=wd[c]*0.5; var b=br[c] if sd>0 else bl[c]; var o=[]
				for x in [[h-0.02,-0.012],[h+0.6,-0.05],[(h+b)*0.5+0.4,-0.08],[b,-0.08],[b+2.8,-0.10]]: o.append(rp(c,sd*x[0],x[1]))
				for x in [[b+5.0,0.05],[b+8.5,0.03],[b+13.0,-0.55]]:
					var p=rp(c,sd*x[0]); var t=th(p.x,p.z); p.y=t+x[1] if x[0]>b+6 else lerpf(p.y-0.1,t+0.05,0.55); o.append(p)
				if sd<0: o.reverse()
				return o,
				func(c,k): var u=PackedVector2Array(); u.resize(8); return u),vm,false)
		i=e
	# kerbs
	var v=PackedVector3Array(); var no=PackedVector3Array(); var col=PackedColorArray(); var ix=PackedInt32Array()
	for c in n:
		if absf(kk[c])<0.0065 or mini(c,n-c)<70: continue
		var d=(c+1)%n
		for sd in [-1.0,1.0]:
			var h=wd[c]*0.5; var cc=Color(0.78,0.03,0.03) if (c/1)%2==0 else Color(0.88,0.88,0.86); var o=v.size()
			for e in [[c,h-0.05,0.004],[c,h+0.55,0.055],[c,h+1.0,0.0],[d,h-0.05,0.004],[d,h+0.55,0.055],[d,h+1.0,0.0]]: v.append(rp(e[0],sd*e[1],e[2])); no.append(Vector3.UP); col.append(cc)
			ix.append_array([o,o+3,o+1,o+1,o+3,o+4,o+1,o+4,o+2,o+2,o+4,o+5] if sd>0 else [o,o+1,o+3,o+1,o+4,o+3,o+1,o+2,o+4,o+2,o+5,o+4])
	if ix.size()>0:
		var km=StandardMaterial3D.new(); km.vertex_color_use_as_albedo=true; km.vertex_color_is_srgb=true; km.roughness=0.55; km.cull_mode=BaseMaterial3D.CULL_DISABLED; _mi(mesh(v,no,PackedVector2Array(),col,ix),km,false)
func _barriers():
	var wall=cfg.rail=="wall"; var m=StandardMaterial3D.new()
	if wall: m.albedo_texture=tex("tex/concrete_a"); m.albedo_color=Color(0.85,0.85,0.88); m.roughness=0.8
	else: m.albedo_color=Color(0.62,0.64,0.66); m.metallic=0.85; m.roughness=0.38
	m.cull_mode=BaseMaterial3D.CULL_DISABLED; m.uv1_scale=Vector3(0.4,0.4,1)
	var prof=[[0.0,-0.3],[0.0,0.22],[0.10,0.40],[0.12,0.85],[0.30,0.85],[0.32,-0.3]] if wall else [[0.03,0.34],[-0.045,0.40],[0.03,0.48],[0.03,0.56],[-0.045,0.64],[0.03,0.72],[0.05,0.72],[0.05,0.34]]
	var posts=[]; var i=0
	while i<n:
		var e=mini(i+64,n)
		for sd in [-1.0,1.0]:
			_mi(_strip(i,e,func(c):
				var b=br[c] if sd>0 else bl[c]; var o=prof.map(func(p): return rp(c,sd*(b+p[0]),p[1])); 
				if sd<0: o.reverse()
				return o,func(c,k): var u=0.0; return PackedVector2Array(prof.map(func(p): return Vector2(k*step,p[1])))),m,true,600.0)
		i=e
	if not wall:
		for c in range(0,n,2):
			for sd in [-1.0,1.0]: var b=br[c] if sd>0 else bl[c]; posts.append(Transform3D(Basis(T[c],Vector3.UP,R[c]),rp(c,sd*(b+0.12),0.2)))
		var bm=BoxMesh.new(); bm.size=Vector3(0.09,1.05,0.12); _multi(bm,m,posts,[],180.0,128.0)
	else:
		# catch fence
		var fm=StandardMaterial3D.new(); fm.albedo_color=Color(0.30,0.32,0.34); fm.metallic=0.8; fm.roughness=0.4
		for c in range(0,n,2):
			for sd in [-1.0,1.0]: var b=br[c] if sd>0 else bl[c]; posts.append(Transform3D(Basis(T[c],Vector3.UP,R[c]),rp(c,sd*(b+0.2),1.7)))
		var bm=BoxMesh.new(); bm.size=Vector3(0.07,1.9,0.07); _multi(bm,fm,posts,[],200.0,128.0)
		var cab=[]; for c in n:
			for sd in [-1.0,1.0]:
				var b=br[c] if sd>0 else bl[c]; var b2=br[(c+1)%n] if sd>0 else bl[(c+1)%n]
				for h in [1.15,1.55,1.95,2.35,2.62]: var a=rp(c,sd*(b+0.2),h); var z=rp((c+1)%n,sd*(b2+0.2),h); var d=z-a; cab.append(Transform3D(Basis.looking_at(d.normalized())*Basis.from_scale(Vector3(1,1,d.length())),(a+z)*0.5))
		var cm=BoxMesh.new(); cm.size=Vector3(0.022,0.022,1.0); _multi(cm,fm,cab,[],110.0,64.0)
## generic chunked multimesh. xf: Array[Transform3D], cus: Array[Color]
func _multi(m:Mesh,mat:Material,xf:Array,cus:Array,end:float,cell:=128.0,begin:=0.0,shadow:=true,aabbm:=0.0):
	var g={}
	for i in xf.size(): var k=Vector2i((xf[i].origin.x/cell) as int,(xf[i].origin.z/cell) as int); if not g.has(k): g[k]=PackedInt32Array()
	for i in xf.size(): var k=Vector2i((xf[i].origin.x/cell) as int,(xf[i].origin.z/cell) as int); g[k].append(i)
	var st=16 if cus.size()>0 else 12
	for k in g:
		var ids=g[k]; var mm=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_custom_data=cus.size()>0; mm.mesh=m; mm.instance_count=ids.size(); var o=Vector3.ZERO; for i in ids: o+=xf[i].origin
		o/=ids.size(); var b=PackedFloat32Array(); b.resize(ids.size()*st); var w=0
		for i in ids:
			var t:Transform3D=xf[i]; var B=t.basis; var d=t.origin-o; b[w]=B.x.x;b[w+1]=B.y.x;b[w+2]=B.z.x;b[w+3]=d.x;b[w+4]=B.x.y;b[w+5]=B.y.y;b[w+6]=B.z.y;b[w+7]=d.y;b[w+8]=B.x.z;b[w+9]=B.y.z;b[w+10]=B.z.z;b[w+11]=d.z
			if st==16: var c:Color=cus[i]; b[w+12]=c.r;b[w+13]=c.g;b[w+14]=c.b;b[w+15]=c.a
			w+=st
		mm.buffer=b; var x=MultiMeshInstance3D.new(); x.multimesh=mm; x.material_override=mat; x.position=o; x.layers=bit; x.visibility_range_end=end; x.visibility_range_begin=begin; x.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		x.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; if aabbm>0: x.extra_cull_margin=aabbm
		add_child(x)
static func lod_meshes(path:String)->Array:
	var s=(load(path) as PackedScene).instantiate(); var o=[]
	for c in s.find_children("*","MeshInstance3D",true,false): o.append([str(c.name),c.mesh])
	o.sort_custom(func(a,b): return a[0]<b[0]); s.free(); return o.map(func(x): return x[1])
static func with_mats(m:Mesh,f:Callable)->Mesh:
	var d=m.duplicate(); for i in d.get_surface_count(): d.surface_set_material(i,f.call(d.surface_get_material(i).resource_name if d.surface_get_material(i) else ""))
	return d
func _objects():
	var j=get_meta("j"); var a=FileAccess.get_file_as_bytes("res://assets/worlds/"+id+"_o.bin").to_float32_array(); var trees={}
	for k in 3: trees.merge(JSON.parse_string(FileAccess.get_file_as_string("res://assets/props/trees%d.json"%k)))
	var bark=StandardMaterial3D.new(); bark.albedo_texture=tex("tex/bark_a"); bark.normal_enabled=false; bark.roughness=0.95; bark.vertex_color_use_as_albedo=false
	for kind in j.objects:
		var o=int(j.objects[kind][0]); var c=int(j.objects[kind][1]); var st=int(j.objects[kind][2]); var X=[]; var E=[]
		for i in c: var w=o+i*st; X.append([Vector3(a[w],a[w+1],a[w+2]),a[w+3],a[w+4]]); if st>5: E.append([a[w+5],a[w+6] if st>6 else 0.0,a[w+7] if st>7 else 0.0])
		if trees.has(kind):
			var keep=1.0 if q>=0.99 else 0.62+0.38*q; var xf=[]; for i in X.size(): if fposmod(i*0.618,1.0)<=keep: xf.append(Transform3D(Basis(Vector3.UP,X[i][2]).scaled(Vector3.ONE*X[i][1]),X[i][0]-Vector3(0,0.15,0)))
			var tr=0.45 if kind!="sakura" else 0.7; var lm=smat("foliage",{"tex":tex("tex/"+trees[kind].tex),"trans":tr,"snow":0.0,"cov":0.05 if trees[kind].tex=="leaf_palm" else 0.28}); mats.append(lm)
			var L=lod_meshes("res://assets/props/"+kind+".glb").map(func(m): return with_mats(m,func(nm): return bark if nm=="bark" else lm)); var d0=95.0*q; var d1=230.0*q
			_multi(L[0],null,xf,[],d0,72.0); _multi(L[1],null,xf,[],d1,72.0,d0,q>0.7); var s=float(trees[kind].size); var qm=QuadMesh.new(); qm.size=Vector2(s,s); qm.center_offset=Vector3(0,s*0.5,0)
			_multi(qm,smat("impostor",{"tex":tex("props/"+kind+"_imp"),"trans":tr*0.7}),xf,[],2600.0,144.0,d1,false,8.0)
		elif kind=="rock":
			var rk={"alps":"rock","iceland":"lava","sakura":"mossy_rock"}.get(id,"sandstone"); var rm=StandardMaterial3D.new(); rm.albedo_texture=tex("tex/"+rk+"_a"); rm.albedo_color=cfg.tint_r; rm.uv1_triplanar=true; rm.uv1_world_triplanar=true; rm.uv1_scale=Vector3.ONE*0.32; rm.roughness=0.9
			for v in 3:
				var xf=[]; for i in range(v,X.size(),3): xf.append(Transform3D(Basis(Vector3.UP,X[i][2]).scaled(Vector3.ONE*X[i][1]),X[i][0]+Vector3(0,X[i][1]*0.12,0)))
				var L=lod_meshes("res://assets/props/rock%d.glb"%v); _multi(L[0],rm,xf,[],80.0*q,96.0); _multi(L[1],rm,xf,[],700.0,96.0,80.0*q)
		elif kind=="tower":
			var xf=[]; var cu=[]; for i in X.size(): xf.append(Transform3D(Basis(Vector3.UP,X[i][2])*Basis.from_scale(Vector3(E[i][0],X[i][1],E[i][1])),X[i][0])); cu.append(Color(E[i][2],0,0,0))
			var bm=BoxMesh.new(); bm.size=Vector3.ONE; bm=_unit_box(); _multi(bm,smat("facade",{"style":1.0 if id=="desert" else 0.0,"wall_a":tex("tex/concrete_a"),"signs":tex("tex/signs")}),xf,cu,20000.0,320.0)
		elif kind in ["villa","chalet","minka"]:
			var bx=[]; var cu=[]; var rf=[]
			for i in X.size():
				var e=E[i][0]; var s=X[i][1]; var sz=Vector3(8.0+4.0*fposmod(e*7.0,1.0),(5.2 if kind!="villa" else (6.2 if e<0.6 else 9.3)),7.5+3.0*fposmod(e*13.0,1.0))*s; var B=Basis(Vector3.UP,X[i][2]); var p=X[i][0]-Vector3(0,1.6,0); sz.y+=1.6; bx.append(Transform3D(B*Basis.from_scale(sz),p)); cu.append(Color(e,0,0,0)); var ov=1.10 if kind=="villa" else 1.28; rf.append(Transform3D(B*Basis.from_scale(Vector3(sz.x*ov,(1.9 if kind=="villa" else 3.4)*s,sz.z*ov)),p+Vector3(0,sz.y-0.02,0)))
			_multi(_unit_box(),smat("facade",{"style":2.0 if kind=="villa" else 3.0,"wall_a":tex("tex/plaster_a") if kind=="villa" else tex("tex/bark_a")}),bx,cu,2600.0,256.0)
			var rm=StandardMaterial3D.new(); rm.albedo_texture=tex("tex/roof_tiles_a"); rm.uv1_scale=Vector3(4,3,1); rm.roughness=0.9; if kind!="villa": rm.albedo_color=Color(0.32,0.30,0.30)
			_multi(_roof(),rm,rf,[],2600.0,256.0)
		elif kind=="burj":
			var bs=[]; var cu=[]; var y=0.0; var p=X[0][0]
			for k in 26:
				var w=lerpf(74.0,9.0,pow(k/25.0,0.72)); var h=34.0
				for r in 3: bs.append(Transform3D(Basis(Vector3.UP,r*TAU/3.0)*Basis.from_scale(Vector3(w*(1.0 if (k+r)%3 else 0.82),h,w*0.36)),p+Vector3(0,y,0))); cu.append(Color(0.33,0,0,0))
				y+=h*(0.93 if k<22 else 0.7)
			_multi(_unit_box(),smat("facade",{"style":1.0,"wall_a":tex("tex/concrete_a"),"signs":tex("tex/signs")}),bs,cu,30000.0,2000.0); var cy=CylinderMesh.new(); cy.top_radius=0.4; cy.bottom_radius=3.5; cy.height=150; cy.radial_segments=8; var sm=StandardMaterial3D.new(); sm.metallic=0.9; sm.roughness=0.3; sm.albedo_color=Color(0.7,0.72,0.75); _mi(cy,sm).position=p+Vector3(0,y+70,0)
		elif kind=="tokyotower":
			var p=X[0][0]; var mt=StandardMaterial3D.new(); mt.albedo_color=Color(0.85,0.16,0.04); mt.roughness=0.5; mt.emission_enabled=true; mt.emission=Color(1.0,0.28,0.05); mt.emission_energy_multiplier=0.0; set_meta("tt",mt); var bs=[]; var wf=func(y): return 42.0*pow(1.0-y/255.0,1.7)+3.5
			var seg=func(A:Vector3,B:Vector3,w:float): var d=B-A; bs.append(Transform3D(Basis.looking_at(d.normalized(),Vector3.FORWARD if absf(d.normalized().y)>0.98 else Vector3.UP)*Basis.from_scale(Vector3(w,w,d.length())),(A+B)*0.5+p))
			for k in 22:
				var y0=k*11.0; var y1=y0+11.0; var a0=wf.call(y0); var a1=wf.call(y1); var c0=[Vector3(-a0,y0,-a0),Vector3(a0,y0,-a0),Vector3(a0,y0,a0),Vector3(-a0,y0,a0)]; var c1=[Vector3(-a1,y1,-a1),Vector3(a1,y1,-a1),Vector3(a1,y1,a1),Vector3(-a1,y1,a1)]
				for s in 4: seg.call(c0[s],c1[s],lerpf(2.6,0.9,k/22.0)); seg.call(c0[s],c1[(s+1)%4],0.6); seg.call(c0[(s+1)%4],c1[s],0.6); seg.call(c1[s],c1[(s+1)%4],0.8)
			seg.call(Vector3(0,242,0),Vector3(0,330,0),1.6); var bm=BoxMesh.new(); bm.size=Vector3.ONE; _multi(bm,mt,bs,[],20000.0,4000.0); var dk=[Transform3D(Basis.from_scale(Vector3(34,12,34)),p+Vector3(0,120,0)),Transform3D(Basis.from_scale(Vector3(12,7,12)),p+Vector3(0,205,0))]; _multi(_unit_box(),smat("facade",{"style":0.0,"wall_a":tex("tex/concrete_a"),"signs":tex("tex/signs")}),dk,[Color(0.1,0,0,0),Color(0.1,0,0,0)],20000.0,4000.0)
static var _ub:ArrayMesh; static var _rf:ArrayMesh
static func _unit_box()->ArrayMesh:
	if _ub: return _ub
	var v=PackedVector3Array(); var no=PackedVector3Array(); var ix=PackedInt32Array()
	for f in [[Vector3(1,0,0),Vector3(0,0,-1)],[Vector3(-1,0,0),Vector3(0,0,1)],[Vector3(0,0,1),Vector3(1,0,0)],[Vector3(0,0,-1),Vector3(-1,0,0)]]:
		var o=v.size(); for c in [[-0.5,0.0],[0.5,0.0],[0.5,1.0],[-0.5,1.0]]: v.append(f[0]*0.5+f[1]*c[0]+Vector3(0,c[1],0)); no.append(f[0])
		ix.append_array([o,o+2,o+1,o,o+3,o+2])
	var o=v.size(); for c in [Vector3(-0.5,1,0.5),Vector3(0.5,1,0.5),Vector3(0.5,1,-0.5),Vector3(-0.5,1,-0.5)]: v.append(c); no.append(Vector3.UP)
	ix.append_array([o,o+2,o+1,o,o+3,o+2]); _ub=mesh(v,no,PackedVector2Array(),PackedColorArray(),ix); return _ub
static func _roof()->ArrayMesh:
	if _rf: return _rf
	var v=PackedVector3Array(); var no=PackedVector3Array(); var uv=PackedVector2Array(); var ix=PackedInt32Array(); var A=Vector3(-0.5,0,0.5); var B=Vector3(0.5,0,0.5); var C=Vector3(0.5,0,-0.5); var DD=Vector3(-0.5,0,-0.5); var E=Vector3(-0.28,1,0); var F=Vector3(0.28,1,0)
	for t in [[A,B,F],[A,F,E],[C,DD,E],[C,E,F],[B,C,F],[DD,A,E],[A,C,B],[A,DD,C]]:
		var nn=(t[1]-t[0]).cross(t[2]-t[0]).normalized(); for p in t: v.append(p); no.append(nn); uv.append(Vector2(p.x+p.z*0.5,p.y))
		var o=v.size(); ix.append_array([o-3,o-1,o-2])
	_rf=mesh(v,no,uv,PackedColorArray(),ix); return _rf
func _grass():
	if cfg.gdens<=0.0 or q<0.35: return
	var v=PackedVector3Array(); var uv=PackedVector2Array(); var no=PackedVector3Array(); var ix=PackedInt32Array()
	for k in 3:
		var d=Vector3(cos(k*1.047+0.3),0,sin(k*1.047+0.3))*0.27; var o=v.size(); for c in [[-1,0],[1,0],[1,1],[-1,1]]: v.append(d*c[0]+Vector3(0,c[1]*0.44-0.03,0)); uv.append(Vector2(c[0]*0.5+0.5,1-c[1])); no.append(Vector3.UP)
		ix.append_array([o,o+2,o+1,o,o+3,o+2])
	var gm=mesh(v,no,uv,PackedColorArray(),ix); var rg=RandomNumberGenerator.new(); rg.seed=7; var xf=[]; var per=int(44*cfg.gdens*q)+1; var pr=clampf(cfg.gdens*q*1.2,0.05,1.0)
	for c in n:
		if mini(c,n-c)<48: continue
		for sd in [-1.0,1.0]:
			var b=br[c] if sd>0 else bl[c]
			for k in per:
				if rg.randf()>pr: continue
				var x=b-1.0+pow(rg.randf(),1.35)*21.0; var p=rp(c,sd*x)+T[c]*rg.randf_range(-1,1); var t=th(p.x,p.z); p.y=lerpf(p.y-0.08,t,smoothstep(b+2.8,b+7.0,x)); if sea!=null and p.y<float(sea)+1.5: continue
				xf.append(Transform3D(Basis(Vector3.UP,rg.randf()*TAU).scaled(Vector3(1.7,rg.randf_range(0.6,1.2),1.7)*rg.randf_range(0.45,1.15)*(0.55 if x<b+0.4 else 1.0)),p))
	_multi(gm,smat("grass",{"tex":tex("tex/"+cfg.grass),"tint":cfg.gtint,"fade":80.0*q}),xf,[],100.0*q,48.0,0.0,false)
func _gate():
	var z0=-42; var z1=42; var hw=8.35; var v=PackedVector3Array(); var no=PackedVector3Array(); var uv=PackedVector2Array(); var ix=PackedInt32Array(); var A=[]; var g=20
	for k in g+1: var t=float(k)/g; var a=PI*t; A.append(Vector2(-cos(a)*hw*(1.0 if absf(cos(a))<1 else 1.0),pow(sin(a),0.62)*7.4-0.2))
	for i in range(z0,z1+1):
		var c=posmod(i,n)
		for k in g+1: v.append(P[c]+R[c]*A[k].x+Vector3(0,A[k].y,0)); no.append((-R[c]*A[k].x-Vector3(0,A[k].y-1.0,0)).normalized()); uv.append(Vector2(float(k)/g,(i-z0)*step))
	for a in z1-z0:
		for b in g: var o=a*(g+1)+b; ix.append_array([o,o+g+1,o+1,o+1,o+g+1,o+g+2])
	_mi(mesh(v,no,uv,PackedColorArray(),ix),smat("tunnel",{"ca":cfg.ca,"c_a":tex("tex/concrete_a"),"c_n":tex("tex/concrete_n")}),true)
	# curtain + mouths
	var cq=QuadMesh.new(); cq.size=Vector2(17.4,9.0); portal_mat=smat("portal",{"ca":cfg.ca}); var pm=_mi(cq,portal_mat,false); pm.transform=at(0,0,3.6)
	var em=StandardMaterial3D.new(); em.albedo_color=Color(0.02,0.02,0.02); em.emission_enabled=true; em.emission=cfg.ca; em.emission_energy_multiplier=6.0; var cm=StandardMaterial3D.new(); cm.albedo_texture=tex("tex/concrete_a"); cm.albedo_color=Color(0.35,0.36,0.38); cm.uv1_triplanar=true; cm.uv1_scale=Vector3.ONE*0.3
	for e in [z0,z1]:
		var bs=[]; var bc=[]; var x0=at(e*step,0)
		for k in g: var a=A[k]; var b=A[k+1]; var d=b-a; var m=(a+b)*0.5; var B=Basis(Vector3.FORWARD*-1,atan2(d.y,d.x)); bs.append(x0*Transform3D(B*Basis.from_scale(Vector3(d.length()*1.02,0.10,0.9)),Vector3(m.x*1.01,m.y*1.01+0.02,0))); bc.append(x0*Transform3D(B*Basis.from_scale(Vector3(d.length()*1.12,1.5,2.4)),Vector3(m.x*1.11,m.y*1.10+0.1,0)))
		var bm=BoxMesh.new(); bm.size=Vector3.ONE; _multi(bm,em,bs,[],3000.0,4000.0); _multi(bm,cm,bc,[],3000.0,4000.0)
	var x1=at(z0*step,0); var lb=Label3D.new(); lb.font_size=220; lb.pixel_size=0.0075; lb.outline_size=0; lb.modulate=Color(1,1,1); lb.layers=bit; lb.shaded=false; lb.transform=x1*Transform3D(Basis(),Vector3(0,9.4,1.4)); add_child(lb); next_label=lb; lb.text="WORLD GATE"
	for k in 5: var l=OmniLight3D.new(); l.omni_range=22; l.light_energy=2.2; l.light_color=Color(1,0.95,0.88).lerp(cfg.ca,0.35); l.layers=bit; l.light_cull_mask=bit; add_child(l); l.transform=at((k-2)*32.0,0,5.6)
	# earth berm over the tunnel
	var bv=PackedVector3Array(); var bn=PackedVector3Array(); var bi=PackedInt32Array(); var pf=[[-15.0,-0.6],[-11.0,3.0],[-7.0,8.0],[-2.5,9.4],[2.5,9.4],[7.0,8.0],[11.0,3.0],[15.0,-0.6]]; var np=[[-1,0.4],[-0.8,0.6],[-0.5,0.85],[-0.1,1],[0.1,1],[0.5,0.85],[0.8,0.6],[1,0.4]]
	for i in range(z0,z1+1):
		var c=posmod(i,n); for k in 8: bv.append(P[c]+R[c]*pf[k][0]+Vector3(0,pf[k][1],0)); bn.append((R[c]*np[k][0]+Vector3(0,np[k][1],0)).normalized())
	for a in z1-z0:
		for b in 7: var o=a*8+b; bi.append_array([o,o+8,o+1,o+1,o+8,o+9])
	_mi(mesh(bv,bn,PackedVector2Array(),PackedColorArray(),bi),ground_mat("verge") if id!="tokyo" else cm)
func _lamps():
	if cfg.lamp<=0.0: return
	var s=130.0; var k=0; var ps=[]; var hs=[]; var hm=StandardMaterial3D.new(); hm.albedo_color=Color(0.1,0.1,0.1); hm.emission_enabled=true; hm.emission=Color(1.0,0.78,0.5) if id!="tokyo" else Color(0.85,0.92,1.0); hm.emission_energy_multiplier=0.0; set_meta("lamp",hm)
	while s<length-130:
		var c=int(s/step)%n; var sd=1.0 if k%2 else -1.0; var b=br[c] if sd>0 else bl[c]; var x=Transform3D(Basis(R[c]*sd,Vector3.UP,T[c]*sd),rp(c,sd*(b+0.9))); ps.append(x*Transform3D(Basis.from_scale(Vector3(0.13,8.2,0.13)),Vector3(0,4.0,0))); ps.append(x*Transform3D(Basis.from_scale(Vector3(2.6,0.09,0.09)),Vector3(-1.2,8.05,0))); hs.append(x*Transform3D(Basis.from_scale(Vector3(0.95,0.07,0.30)),Vector3(-2.2,7.98,0))); lamps.append(x*Vector3(-2.2,7.85,0)); s+=cfg.lamp; k+=1
	var bm=BoxMesh.new(); bm.size=Vector3.ONE; var m=StandardMaterial3D.new(); m.albedo_color=Color(0.2,0.21,0.22); m.metallic=0.7; m.roughness=0.45; _multi(bm,m,ps,[],700.0,200.0); _multi(bm,hm,hs,[],2500.0,400.0,0.0,false)
func _signs():
	var ch=Image.create(256,128,false,Image.FORMAT_RGBA8); ch.fill(Color(0.02,0.02,0.02))
	for y in 128:
		for x in 256: var u=fposmod(x+absf(y-64.0)*1.0,85.33); if u<40.0 and y>8 and y<120 and x>6 and x<250: ch.set_pixel(x,y,Color(1.0,0.82,0.05))
	ch.generate_mipmaps(); var tx=ImageTexture.create_from_image(ch); var m=StandardMaterial3D.new(); m.albedo_texture=tx; m.roughness=0.4; m.emission_enabled=true; m.emission_texture=tx; m.emission_energy_multiplier=0.35; m.cull_mode=BaseMaterial3D.CULL_DISABLED; var L=[]; var c=0
	while c<n:
		if absf(kk[c])>0.0125 and mini(c,n-c)>75:
			var sd=1.0 if kk[c]>0 else -1.0; var b=br[c] if sd>0 else bl[c]; var x=Basis(T[c]*sd,Vector3.UP,-R[c]*sd) # arrows point into the turn
			L.append(Transform3D(x*Basis.from_scale(Vector3(-sd*sd*2.2,1.1,1)),rp(c,sd*(b+0.7),1.55))); c+=5
		else: c+=1
	var qm=QuadMesh.new(); _multi(qm,m,L,[],500.0,200.0)
func set_visible_world(v:bool): visible=v
var _pool:=[]; var _lk:=-1
## a small pool of real lights follows the camera along the street lamps
func light_lamps(p:Vector3,v:float,count:=12):
	if lamps.is_empty(): return
	if _pool.is_empty():
		for i in count: var l=SpotLight3D.new(); l.layers=bit; l.light_cull_mask=bit; l.spot_range=26; l.spot_angle=68; l.spot_angle_attenuation=0.7; l.spot_attenuation=0.9; l.light_color=Color(1.0,0.80,0.55) if id!="tokyo" else Color(0.86,0.93,1.0); l.shadow_enabled=false; l.light_specular=0.6; l.visible=false; add_child(l); _pool.append(l)
	var on=v>0.03; var b=0; var bd=1e18
	for i in range(0,lamps.size()): var d=(lamps[i]-p).length_squared(); if d<bd: bd=d; b=i
	for i in _pool.size():
		var l=_pool[i]; var k=posmod(b-_pool.size()/3+i,lamps.size()); l.visible=on; l.light_energy=v*7.0
		if l.get_meta("k",-1)!=k:
			l.set_meta("k",k)
			if id=="tokyo": l.light_color=[Color(0.86,0.93,1.0),Color(1.0,0.35,0.65),Color(0.86,0.93,1.0),Color(0.35,0.75,1.0)][k%4]
			l.global_transform=Transform3D(Basis(Vector3.RIGHT,-PI*0.5),lamps[k])
func night(v:float):
	if has_meta("lamp"): get_meta("lamp").emission_energy_multiplier=v*9.0
	if has_meta("tt"): get_meta("tt").emission_energy_multiplier=0.03+v*1.1
