shader_type sky;
render_mode disable_fog;
#include "res://shaders/skylib.gdshaderinc"
uniform float aurora=0.0; uniform float exposure=1.0; uniform vec3 ground_col:source_color=vec3(0.12,0.12,0.11); uniform sampler2D dome:filter_linear,repeat_disable;
uniform float scene=0.0; // what stands around the road in reflections: 0 open dunes, 1 trees and hills, 2 city
uniform vec3 scene_col:source_color=vec3(0.12,0.15,0.08); uniform float neon=0.0;
float hs(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
vec4 skyline(vec3 d,vec3 l,vec3 lc,vec3 am){
	vec2 c=normalize(d.xz+vec2(1e-5)); float e=d.y/max(length(d.xz),1e-3); float az=atan(c.y,c.x)/TAU+0.5; float face=0.35+0.65*clamp(-dot(c,normalize(l.xz+vec2(1e-5))),0.0,1.0);
	if(scene>1.5){
		float N=44.0; float b=floor(az*N); float h=0.07+0.52*pow(hs(vec2(b,3.0)),2.2); float h2=0.10+0.20*hs(vec2(floor(az*N*0.5+0.4),9.0)); bool nearer=e<h; float top=max(h,h2); float bid=nearer?b:b*0.5+77.0;
		vec3 al=mix(vec3(0.16,0.17,0.19),vec3(0.42,0.40,0.38),hs(vec2(bid,5.0))); vec3 col=al*(am*0.55+lc*face*0.30); vec2 w=vec2(az*N*7.0,e*46.0); vec2 f=fract(w); float win=step(0.18,f.x)*step(f.x,0.82)*step(0.25,f.y)*step(f.y,0.80); col=mix(col,am*0.9,win*0.45);
		float on=step(0.52,hs(floor(w)+bid)); vec3 wc=mix(vec3(1.0,0.72,0.42),vec3(0.70,0.85,1.0),hs(floor(w)+3.0)); col+=wc*win*on*night*0.55;
		float sign=step(0.62,hs(vec2(bid,11.0)))*step(0.03,e)*step(e,0.13)*step(0.2,fract(az*N))*step(fract(az*N),0.8); vec3 nc=0.5+0.5*cos(TAU*(hs(vec2(bid,17.0))+vec3(0.0,0.33,0.67))); col+=nc*nc*sign*night*neon*2.6;
		return vec4(col,smoothstep(0.012,-0.012,e-top));
	}
	float n=textureLod(noise2,c*0.33+0.37,2.0).r, m=textureLod(noise2,c*2.1+0.11,1.0).r, k=textureLod(noise2,c*6.3+vec2(e*3.0,0.7),0.0).r; float h=scene<0.5?0.015+0.05*n:0.02+0.10*n+0.22*pow(m,2.0)+0.035*k;
	vec3 col=scene_col*(0.55+0.9*k)*(am*0.75+lc*face*0.42); return vec4(col,smoothstep(0.010,-0.010,e-h));
}
void sky(){
	vec3 d=EYEDIR; vec3 s=normalize(sun_dir); vec3 sunT,l,lc,am; light_env(s,sunT,l,lc,am);
	vec3 a=atmos(d,s); float up=max(d.y,0.0); a+=vec3(0.010,0.018,0.040)*night*(0.55+0.45*(1.0-up)); a+=city_glow*night*exp(-up*5.5)*0.5; a*=mix(1.0,0.55,storm);
	vec4 c=vec4(0.0,0.0,0.0,1.0); if(d.y>0.0){ vec2 q=d.xz/(1.0+d.y)/1.02*0.5+0.5; vec2 e=0.5/vec2(textureSize(dome,0)); vec4 k=(textureLod(dome,q+e,0.0)+textureLod(dome,q-e,0.0)+textureLod(dome,q+vec2(e.x,-e.y),0.0)+textureLod(dome,q+vec2(-e.x,e.y),0.0))*0.25; c=mix(vec4(0.0,0.0,0.0,1.0),k,smoothstep(0.004,0.035,d.y)); }
	vec3 hz=a/max(max(a.r,max(a.g,a.b)),0.001); vec3 res=a*c.a+c.rgb*mix(vec3(1.0),hz,0.25);
	float clear=c.a*(1.0-storm*0.9);
	if(!AT_CUBEMAP_PASS){
		float cs=dot(d,s); float disc=smoothstep(0.99988,0.99996,cs);
		res+=sunT*sun_tint*(disc*420.0*c.a*c.a+pow(max(cs,0.0),900.0)*5.0*c.a+pow(max(cs,0.0),60.0)*0.35*(1.0-storm*0.9)*(0.3+0.7*c.a));
		if(night>0.02&&d.y>0.0){
			vec3 m=normalize(moon_dir); float mc=dot(d,m); float md=smoothstep(0.99985,0.99990,mc); vec3 mu=normalize(cross(m,vec3(0.0,1.0,0.0))); vec2 mp=vec2(dot(d,mu),dot(d,cross(mu,m)))*70.0;
			res+=vec3(1.0,0.95,0.86)*night*(c.a*md*(0.75+0.5*texture(noise2,mp*0.35).r)*2.4+c.a*pow(max(mc,0.0),700.0)*0.16+pow(max(mc,0.0),40.0)*0.022*(0.3+0.7*c.a));
			vec3 g=d*190.0; vec3 id=floor(g); vec3 f=fract(g)-0.5; float h=fract(sin(dot(id,vec3(12.99,78.23,45.16)))*43758.5); float st=step(0.985,h)*smoothstep(0.32,0.0,length(f))*(0.3+0.7*fract(h*917.0));
			float mw=pow(max(1.0-abs(dot(d,normalize(vec3(0.6,0.35,-0.7)))),0.0),6.0); res+=(vec3(0.85,0.92,1.0)*st*1.6+vec3(0.030,0.030,0.045)*mw*texture(noise2,d.xz*1.5).r)*night*clear*smoothstep(0.0,0.25,d.y);
			if(aurora>0.01){
				vec3 A=vec3(0.0); float jt=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(0.06711056,0.00583715)))); for(int i=0;i<26;i++){ float hh=1.0+(float(i)+jt)*0.040; vec2 p=d.xz/(d.y+0.12)*hh*0.40+vec2(cloud_t*0.004,3.7); float n=textureLod(noise2,p*0.045,5.0).r+0.10*textureLod(noise2,p*0.13+cloud_t*0.0006,4.0).r; float r=abs(fract(n*4.0+0.1)-0.5); float b=exp(-r*r*260.0); float ray=0.45+0.85*textureLod(noise2,vec2(p.x*0.9+p.y*0.35,n*2.0)*0.55+cloud_t*0.0011,2.0).r; float k=float(i)/26.0; A+=mix(vec3(0.05,0.95,0.40),vec3(0.42,0.10,0.80),smoothstep(0.15,1.0,k))*b*ray*exp(-k*2.6)*smoothstep(0.0,0.06,k+0.02); }
				res+=A*0.13*aurora*night*smoothstep(0.03,0.25,d.y)*clear;
			}
		}
	} else {
		if(aurora>0.0&&d.y>0.0) res+=vec3(0.06,0.5,0.28)*aurora*night*0.14*smoothstep(0.0,0.5,d.y);
		vec4 sl=skyline(d,l,lc,am); float dg=smoothstep(-0.30,-0.10,d.y); res=mix(res,sl.rgb,sl.a);
		vec3 road=ground_col*(am*0.9+lc*max(l.y,0.0)*0.45)+city_glow*night*0.06; vec3 vg=mix(scene_col,ground_col,scene>1.5?1.0:0.35)*(am*0.9+lc*max(l.y,0.0)*0.45); res=mix(res,mix(road,vg,dg),smoothstep(0.0,-0.02,d.y));
	}
	COLOR=res*exposure;
}
