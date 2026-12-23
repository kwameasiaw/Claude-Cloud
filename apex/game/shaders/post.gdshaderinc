// final image pass: speed blur along the optical flow, rain on the lens, aberration, vignette, world-gate flash
uniform vec2 foe=vec2(0.5,0.45); uniform vec2 pan=vec2(0.0); uniform float blur=0.5; uniform float speed=0.0; uniform float drops=0.0; uniform float flash=0.0; uniform vec3 flash_col:source_color=vec3(0.5,0.8,1.0); uniform float t=0.0; uniform float vig=0.30; uniform int samples=7; uniform vec4 car=vec4(0.5,0.75,0.2,0.22); uniform float asp=1.6;
float h(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
vec3 drop(vec2 uv,float sc,float tt){ vec2 a=vec2(6.0,1.0); vec2 g=uv*sc*a; g.y+=tt*0.35*(1.0+speed); vec2 id=floor(g); g.y+=h(vec2(id.x,3.1))*7.0; id=floor(g); vec2 f=fract(g)-vec2(0.5,0.0); float n=h(id); float x=(n-0.5)*0.6; float ti=fract(tt*0.6+n); float y=(smoothstep(0.0,0.85,ti)*smoothstep(1.0,0.85,ti)-0.5)*0.9+0.5; vec2 p=vec2(x,y); float d=length((f-p)*a.yx); float m=smoothstep(0.34,0.0,d); float tr=smoothstep(0.16,0.0,abs(f.x-x))*smoothstep(-0.02,0.02,f.y-y)*smoothstep(1.0,y,f.y)*0.35; return vec3((f-p)*m,m+tr); }
vec3 post(sampler2D tx,vec2 uv,vec2 fc){
	vec2 cc=uv-0.5;
	if(drops>0.01){ vec2 q=vec2(uv.x*asp,1.0-uv.y); vec3 a=drop(q,1.3,t),b=drop(q*1.7+3.3,1.7,t*1.2); vec2 c=floor(q*26.0),f=fract(q*26.0)-0.5; float n=h(c); vec2 o=(vec2(n,h(c+7.0))-0.5)*0.6; float s=smoothstep(0.28,0.05,length(f-o))*step(1.0-0.22*drops,n)*smoothstep(1.0,0.2,fract(t*0.13+n*9.0)); vec2 off=(a.xy+b.xy)*0.55*drops+(f-o)*s*0.05; uv+=off*vec2(-1.0,1.0)*0.55; }
	vec2 fl=(uv-foe); float r=length(fl*vec2(asp,1.0)); vec2 ce=(uv-car.xy)/car.zw; float keep=car.z>0.0?smoothstep(0.85,1.35,length(ce)):1.0;
	vec2 vel=(fl*smoothstep(0.10,0.75,r)*speed*0.062+pan)*blur*keep; float L=length(vel); if(L>0.045) vel*=0.045/L;
	float ca=speed*speed*0.0045*dot(cc,cc)*4.0+flash*0.012; vec3 c=vec3(0.0); float jit=h(fc+fract(t)*61.0)-0.5; int n=L*1600.0<1.5?1:samples;
	for(int i=0;i<n;i++){ vec2 q=clamp(uv+vel*((float(i)+0.5+jit*0.8)/float(n)-0.5),vec2(0.001),vec2(0.999)); if(n==1) q=clamp(uv,vec2(0.0),vec2(1.0)); c+=ca>0.0003?vec3(textureLod(tx,q+cc*ca,0.0).r,textureLod(tx,q,0.0).g,textureLod(tx,q-cc*ca,0.0).b):textureLod(tx,q,0.0).rgb; }
	c/=float(n); c*=1.0-vig*smoothstep(0.30,1.0,dot(cc,cc)*2.0); c+=(h(fc+fract(t*1.7)*91.0)-0.5)*0.012; return mix(c,flash_col*1.25,clamp(flash,0.0,1.0));
}
