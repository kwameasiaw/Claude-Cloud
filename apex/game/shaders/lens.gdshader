shader_type spatial;
render_mode unshaded,depth_test_disabled,depth_draw_never,cull_disabled,shadows_disabled,fog_disabled;
// full-screen: camera motion blur, rain on the lens, speed aberration, vignette, warp flash
uniform sampler2D scr:hint_screen_texture,filter_linear_mipmap,repeat_disable; uniform sampler2D dep:hint_depth_texture,filter_nearest;
uniform mat4 prev_vp; uniform float blur=0.6; uniform float drops=0.0; uniform float speed=0.0; uniform float flash=0.0; uniform vec3 flash_col:source_color=vec3(0.5,0.8,1.0); uniform float t=0.0; uniform float near_keep=7.5; uniform float vig=0.32; uniform int samples=7;
float h(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
void vertex(){ POSITION=vec4(VERTEX.xy,1.0,1.0); }
vec3 drop(vec2 uv,float sc,float tt){ vec2 a=vec2(6.0,1.0); vec2 g=uv*sc*a; g.y+=tt*0.35*(1.0+speed); vec2 id=floor(g); g.y+=h(vec2(id.x,3.1))*7.0; id=floor(g); vec2 f=fract(g)-vec2(0.5,0.0); float n=h(id); float x=(n-0.5)*0.6; float ti=fract(tt*0.6+n); float y=(smoothstep(0.0,0.85,ti)*smoothstep(1.0,0.85,ti)-0.5)*0.9+0.5; vec2 p=vec2(x,y); float d=length((f-p)*a.yx); float m=smoothstep(0.34,0.0,d); float tr=smoothstep(0.16,0.0,abs(f.x-x))*smoothstep(-0.02,0.02,f.y-y)*smoothstep(1.0,y,f.y)*0.35; return vec3((f-p)*m,m+tr); }
void fragment(){
	vec2 uv=SCREEN_UV; float asp=VIEWPORT_SIZE.x/VIEWPORT_SIZE.y; vec2 off=vec2(0.0); float dm=0.0;
	if(drops>0.01){ vec2 q=vec2(uv.x*asp,1.0-uv.y); vec3 a=drop(q,1.3,t),b=drop(q*1.7+3.3,1.7,t*1.2); vec2 c=floor(q*26.0),f=fract(q*26.0)-0.5; float n=h(c); vec2 o=(vec2(n,h(c+7.0))-0.5)*0.6; float s=smoothstep(0.28,0.05,length(f-o))*step(1.0-0.22*drops,n)*smoothstep(1.0,0.2,fract(t*0.13+n*9.0)); off=(a.xy+b.xy)*0.55*drops+(f-o)*s*0.05; dm=clamp((a.z+b.z)*drops+s,0.0,1.0); uv+=off*vec2(-1.0,1.0)*0.55; }
	float z=texture(dep,uv).r; vec4 v=INV_PROJECTION_MATRIX*vec4(uv*2.0-1.0,z,1.0); v.xyz/=v.w; vec4 w=INV_VIEW_MATRIX*vec4(v.xyz,1.0); vec4 p=prev_vp*w; vec2 pu=p.xy/p.w*0.5+0.5; vec2 vel=(uv-pu)*blur*smoothstep(near_keep,near_keep*1.7,-v.z); if(p.w<=0.0) vel=vec2(0.0); float L=length(vel); if(L>0.035) vel*=0.035/L;
	vec2 cc=(uv-0.5); float ca=speed*speed*0.0032*dot(cc,cc)*4.0; vec3 c=vec3(0.0); float jit=h(FRAGCOORD.xy+fract(t)*61.0)-0.5; float lod=dm*0.0;
	for(int i=0;i<samples;i++){ float k=(float(i)+jit)/float(samples)-0.5; vec2 q=clamp(uv+vel*k,vec2(0.001),vec2(0.999)); c+=ca>0.0002?vec3(textureLod(scr,q+cc*ca,lod).r,textureLod(scr,q,lod).g,textureLod(scr,q-cc*ca,lod).b):textureLod(scr,q,lod).rgb; }
	c/=float(samples); c*=1.0-vig*smoothstep(0.25,0.95,dot(cc,cc)*2.0); c=mix(c,flash_col*3.0,flash); ALBEDO=c;
}
