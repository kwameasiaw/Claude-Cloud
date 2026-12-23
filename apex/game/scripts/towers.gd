class_name Towers
## High-rise builder: stepped massing with rounded corners and real parapets, plus instanced facade and roof hardware near the road.
## Unit mesh attributes: UV = inward corner offset (x radius), UV2 = (extra inset m, height offset m), COLOR.r = 1 on corner strips.
static var _m:={}
static func unit(full:bool)->ArrayMesh:
	if _m.has(full): return _m[full]
	var v=PackedVector3Array(); var no=PackedVector3Array(); var uv=PackedVector2Array(); var u2=PackedVector2Array(); var col=PackedColorArray(); var ix=PackedInt32Array(); var seg=3 if full else 1
	var ring=[] # [corner xz, offset (radius units), normal, is_corner_end]
	for c in 4:
		var s=[Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)][c]; var a0=-PI*0.5+c*PI*0.5
		for i in seg+1: var a=a0+PI*0.5*i/seg; var d=Vector2(cos(a),sin(a)); ring.append([s*0.5,d-s,d])
	var k=ring.size(); var add=func(r,y:float,nn:Vector3,ins:float,dy:float,cr:float): v.append(Vector3(r[0].x,y,r[0].y)); no.append(nn); uv.append(r[1]); u2.append(Vector2(ins,dy)); col.append(Color(cr,0,0))
	for i in k:
		var A=ring[i]; var B=ring[(i+1)%k]; var corner=i%(seg+1)!=seg; var na=A[2]; var nb=B[2]
		if not corner: var f=(B[0]+B[1]*0.0-A[0]).normalized(); na=Vector2(f.y,-f.x); nb=na
		var NA=Vector3(na.x,0,na.y); var NB=Vector3(nb.x,0,nb.y); var cr=1.0 if corner else 0.0; var o=v.size()
		add.call(A,0.0,NA,0.0,0.0,cr); add.call(B,0.0,NB,0.0,0.0,cr); add.call(B,1.0,NB,0.0,0.0,cr); add.call(A,1.0,NA,0.0,0.0,cr); ix.append_array([o,o+1,o+2,o,o+2,o+3])
		if full: # coping and the inside of the parapet
			o=v.size(); add.call(A,1.0,Vector3.UP,0.0,0.0,2.0); add.call(B,1.0,Vector3.UP,0.0,0.0,2.0); add.call(B,1.0,Vector3.UP,0.35,0.0,2.0); add.call(A,1.0,Vector3.UP,0.35,0.0,2.0); ix.append_array([o,o+1,o+2,o,o+2,o+3])
			o=v.size(); add.call(A,1.0,-NA,0.35,0.0,2.0); add.call(B,1.0,-NB,0.35,0.0,2.0); add.call(B,1.0,-NB,0.35,-1.05,2.0); add.call(A,1.0,-NA,0.35,-1.05,2.0); ix.append_array([o,o+1,o+2,o,o+2,o+3])
	var o=v.size()
	for i in k: add.call(ring[i],1.0,Vector3.UP,0.35 if full else 0.0,-1.05 if full else 0.0,3.0)
	for i in range(1,k-1): ix.append_array([o,o+i,o+i+1])
	var a=[]; a.resize(Mesh.ARRAY_MAX); a[0]=v; a[1]=no; a[3]=col; a[4]=uv; a[5]=u2; a[12]=ix; var m=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); _m[full]=m; return m
static func box()->ArrayMesh: return RaceWorld._unit_box()
static func facade(style:float)->ShaderMaterial:
	return RaceWorld.smat("facade",{"style":style,"wall_a":RaceWorld.tex("tex/concrete_a"),"wall_n":RaceWorld.tex("tex/concrete_n"),"signs":RaceWorld.tex("tex/signs")})
static func fr(x:float)->float: return x-floorf(x)
## massing: returns [offset xz (fraction), base y, size, radius]
static func tiers(w:float,h:float,d:float,e:float,desert:bool)->Array:
	var t=fr(e*53.7); var rr=fr(e*17.3); var glass=desert or fr(e*7.31)>=0.52; var r=0.12
	if glass and rr>0.45: r=lerpf(0.8,minf(w,d)*0.42,pow(fr(e*71.9),2.0))
	if h<26.0: return [[0,0,0.0,w,h,d,minf(r,3.0)]] if t<0.6 else [[0,0,0.0,w,h*0.72,d,minf(r,2.0)],[0.0,0.0,h*0.72-1.0,w*0.72,h*0.28+1.0,d*0.72,minf(r,2.0)]]
	if desert:
		var o=[]; var y=0.0; var c=3+int(t*3.0)
		for i in c: var f=1.0-0.62*pow(float(i)/c,1.4); var hh=h*([0.46,0.24,0.16,0.09,0.05][i] if c==5 else ([0.5,0.26,0.16,0.08][i] if c==4 else [0.62,0.26,0.12][i])); o.append([0,0,maxf(y-1.0,0.0),w*f,hh+1.0,d*f,minf(r*f,minf(w,d)*f*0.45)]); y+=hh
		return o
	if t<0.28: return [[0,0,0.0,w,h,d,r]]
	if t<0.55: var pod=lerpf(9.0,16.0,rr); return [[0,0,0.0,w,pod,d,minf(r,1.5)],[0,0,pod-1.0,w*0.84,h-pod+1.0,d*0.84,r*0.84]]
	if t<0.80: return [[0,0,0.0,w,h*0.62,d,r],[0,0,h*0.62-1.0,w*0.82,h*0.24+1.0,d*0.82,r*0.8],[0,0,h*0.86-1.0,w*0.56,h*0.14+1.0,d*0.60,r*0.55]]
	return [[-0.22,0,0.0,w*0.56,h,d*0.92,minf(r,3.0)],[0.24,0.0,0.0,w*0.52,h*0.80,d,minf(r,3.0)]]
static func build(W:RaceWorld,X:Array,E:Array,desert:bool):
	var q=W.q; var fm=facade(1.0 if desert else 0.0); var xf=[]; var cu=[]; var kx=[]; var kc=[]; var rx=[]; var rc=[]; var cx=[]; var cc=[]; var g={}
	for c in range(0,W.n,3): var k=Vector2i((W.P[c].x/64.0) as int,(W.P[c].z/64.0) as int); if not g.has(k): g[k]=[]
	for c in range(0,W.n,3): g[Vector2i((W.P[c].x/64.0) as int,(W.P[c].z/64.0) as int)].append(c)
	for i in X.size():
		var p:Vector3=X[i][0]; var h:float=X[i][1]; var w:float=E[i][0]; var d:float=E[i][1]; var e:float=E[i][2]; var B=Basis(Vector3.UP,X[i][2]); var near=1e9; var ck=Vector2i((p.x/64.0) as int,(p.z/64.0) as int); var nc=0
		if not desert:
			for a in range(-3,4):
				for b in range(-3,4):
					for c in g.get(ck+Vector2i(a,b),[]): var dd=Vector2(W.P[c].x-p.x,W.P[c].z-p.z).length(); if dd<near: near=dd; nc=c
		var L=tiers(w,h,d,e,desert); var tn=0
		for t in L:
			var o=p+B*Vector3(t[0]*w,t[2],t[1]*d); xf.append(Transform3D(B*Basis.from_scale(Vector3(t[3],t[4],t[5])),o)); cu.append(Color(e,0.0 if t[2]<=0.0 else 1.0,t[6],t[2]))
			if near<115.0: _dress(W,o,B,t,e,t[2]<=0.0,near,W.P[nc],kx,kc)
			var top=o+Vector3(0,t[4]-1.05,0)
			if tn==L.size()-1 or fr(e*9.7+tn*0.37)>0.5: _roof(top,B,t[3],t[5],e+tn*0.13,h,rx,rc,cx,cc,desert)
			tn+=1
	W._multi(unit(true),fm,xf,cu,650.0,160.0); W._multi(unit(false),fm,xf,cu,20000.0,480.0,650.0,not desert)
	var km=RaceWorld.smat("kit",{"wall_a":RaceWorld.tex("tex/concrete_a"),"signs":RaceWorld.tex("tex/signs")})
	if kx.size(): W._multi(box(),km,kx,kc,260.0*clampf(q,0.6,1.2),64.0,0.0,q>=0.7)
	if rx.size(): W._multi(box(),km,rx,rc,1100.0,240.0,0.0,false)
	if cx.size(): var cy=CylinderMesh.new(); cy.top_radius=0.5; cy.bottom_radius=0.5; cy.height=1.0; cy.radial_segments=14; cy.rings=0; W._multi(cy,km,cx,cc,1100.0,240.0,0.0,false)
static func _roof(top:Vector3,B:Basis,w:float,d:float,e:float,h:float,rx:Array,rc:Array,cx:Array,cc:Array,desert:bool):
	var put=func(x:float,z:float,s:Vector3,y:float,c:Color): rx.append(Transform3D(B*Basis.from_scale(s),top+B*Vector3(x,y,z))); rc.append(c)
	var a=fr(e*13.1); var b=fr(e*29.3); var m=minf(w,d); if m<8.0: return
	put.call((a-0.5)*w*0.3,(b-0.5)*d*0.3,Vector3(m*0.34,3.2+2.0*a,m*0.28),0.0,Color(0.50,0.49,0.47,0.0)) # lift core
	for k in 2+int(b*3.0): put.call((fr(e*3.7+k*0.37)-0.5)*w*0.72,(fr(e*5.9+k*0.61)-0.5)*d*0.72,Vector3(1.6+1.8*fr(a+k*0.3),1.3+0.9*fr(b+k*0.7),1.4+1.4*fr(a*3.0+k*0.5)),0.0,Color(0.62,0.64,0.65,0.1)) # plant
	if not desert and h<75.0 and a>0.35: cx.append(Transform3D(B*Basis.from_scale(Vector3(2.6,2.7,2.6)),top+B*Vector3(-w*0.28,2.7,d*0.26))); cc.append(Color(0.70,0.72,0.70,0.1)); put.call(-w*0.28,d*0.26,Vector3(2.3,1.4,2.3),0.0,Color(0.25,0.26,0.27,0.1))
	if h>70.0 or b>0.7: cx.append(Transform3D(B*Basis.from_scale(Vector3(0.22,9.0+h*0.08,0.22)),top+B*Vector3(w*0.12,4.5+h*0.04,0))); cc.append(Color(0.75,0.22,0.16,0.1) if a>0.5 else Color(0.7,0.7,0.72,0.1))
static func _dress(W:RaceWorld,o:Vector3,B:Basis,t:Array,e:float,ground:bool,near:float,road:Vector3,kx:Array,kc:Array):
	var w:float=t[3]; var h:float=t[4]; var d:float=t[5]; var s1=fr(e*7.31); var s2=fr(e*31.7); var s3=fr(e*91.3); var glass=s1>=0.52; var fh=3.6 if glass else 3.1; var bw=1.7 if glass else lerpf(2.2,3.6,s2); var r:float=t[6]
	var put=func(x:float,y:float,z:float,s:Vector3,c:Color,yaw:=0.0): kx.append(Transform3D(B*Basis(Vector3.UP,yaw)*Basis.from_scale(s),o+B*Vector3(x,y,z))); kc.append(c)
	var wc=Color(0.42,0.43,0.45,0.0).lerp(Color(0.58,0.52,0.46,0.0),s2); if s3>0.7: wc=Color(0.24,0.25,0.27,0.0)
	var lim=minf(h-1.2,48.0); var f0=2 if ground else 1
	if not glass or r<0.6:
		if not glass: # projecting floor slabs
			for f in range(f0,int(lim/fh)+1): put.call(0,f*fh-0.14,0,Vector3(w+0.34,0.30,d+0.34),wc)
		elif near<80.0: # spandrel caps every third floor
			for f in range(f0,int(lim/fh)+1,3): put.call(0,f*fh-0.10,0,Vector3(w+0.24,0.20,d+0.24),Color(0.55,0.57,0.60,0.1))
	# pick the two faces that look at the road
	var lo=B.inverse()*(road-o); var faces=[]
	if absf(lo.x)>w*0.4: faces.append([Vector3(signf(lo.x),0,0),d,w])
	if absf(lo.z)>d*0.4: faces.append([Vector3(0,0,signf(lo.z)),w,d])
	for F in faces:
		var nn:Vector3=F[0]; var L:float=F[1]; var hd:float=F[2]*0.5; var tg=Vector3(-nn.z,0,nn.x); var n=maxi(1,int(L/bw)); var bay=L/n; var yaw=atan2(nn.x,nn.z)
		var pt=func(u:float,out:float)->Vector3: return nn*(hd+out)+tg*u
		if r<0.6 and s2>0.35:
			for k in range(0,n+1,1 if not glass else 3): var p=pt.call((float(k)/n-0.5)*L,0.12); put.call(p.x,4.2 if ground else 0.0,p.z,Vector3(0.34 if not glass else 0.16,lim-(4.2 if ground else 0.0),0.42),wc if not glass else Color(0.50,0.52,0.55,0.1),yaw)
		if not glass:
			if s2<=0.55 and r<0.6: # apartment balconies
				var every=2 if s3>0.4 else 3
				for k in range(int(s3*3.0),n-1,every):
					for f in range(f0,int(lim/fh)): var p=pt.call(((k+0.5)/n-0.5)*L,0.60); put.call(p.x,f*fh+0.02,p.z,Vector3(bay*0.96,0.14,1.20),wc,yaw); var p2=pt.call(((k+0.5)/n-0.5)*L,1.15); put.call(p2.x,f*fh+0.16,p2.z,Vector3(bay*0.96,0.95,0.06),Color(0.66,0.68,0.70,0.0) if s3>0.5 else Color(0.20,0.25,0.28,0.2),yaw)
			if near<70.0: # air conditioning units
				for f in range(f0,int(lim/fh)):
					for k in n:
						if fr(sin(f*12.9+k*78.2+e*431.0)*43758.5)>0.80: var p=pt.call(((k+0.5)/n-0.5)*L+bay*0.36,0.36); put.call(p.x,f*fh+0.20,p.z,Vector3(0.82,0.62,0.34),Color(0.80,0.80,0.77,0.3),yaw)
		if ground and near<90.0:
			var sh=int(L/5.5)
			for k in sh:
				var hh=fr(sin(k*37.7+e*917.0+nn.x*5.1+nn.z*3.3)*9341.7); var u=(k+0.5)*5.5-L*0.5; if nn.x<0.0 or nn.z>0.0: u=u
				if hh<0.55: # shop awning
					var p=pt.call(u,0.62); var col=Color.from_hsv(fr(hh*13.0),0.75,0.42); col.a=0.4; kx.append(Transform3D(B*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,0.30)*Basis.from_scale(Vector3(4.7,0.07,1.30)),o+B*(p+Vector3(0,2.95,0)))); kc.append(col)
				if hh>0.38: # blade sign, end-on to the road
					var ht=2.6+5.0*fr(hh*7.0); var y=4.6+fr(hh*3.0)*4.0; var p=pt.call(u+2.4,0.80); if y+ht<h-1.0: put.call(p.x,y,p.z,Vector3(0.24,ht,1.15),Color(fr(hh*17.0),fr(hh*53.0),ht,0.9),yaw); var p3=pt.call(u+2.4,0.12); put.call(p3.x,y+ht*0.2,p3.z,Vector3(0.10,0.10,0.5),Color(0.2,0.2,0.2,0.1),yaw); put.call(p3.x,y+ht*0.8,p3.z,Vector3(0.10,0.10,0.5),Color(0.2,0.2,0.2,0.1),yaw)
			put.call((nn*(hd+0.10)).x,4.15,(nn*(hd+0.10)).z,Vector3(L*0.98,0.42,0.42),Color(0.16,0.17,0.18,0.1),yaw)
