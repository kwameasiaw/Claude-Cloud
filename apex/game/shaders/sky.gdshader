shader_type sky;
render_mode disable_fog;
#include "res://shaders/skylib.gdshaderinc"
uniform float aurora=0.0; uniform float exposure=1.0; uniform vec3 ground_col:source_color=vec3(0.12,0.12,0.11); uniform sampler2D dome:filter_linear,repeat_disable;
void sky(){
	vec3 d=EYEDIR; vec3 s=normalize(sun_dir); vec3 sunT,l,lc,am; light_env(s,sunT,l,lc,am);
	vec3 a=atmos(d,s); float up=max(d.y,0.0); a+=vec3(0.010,0.018,0.040)*night*(0.55+0.45*(1.0-up)); a+=city_glow*night*exp(-up*5.5)*0.5; a*=mix(1.0,0.55,storm);
	vec4 c=vec4(0.0,0.0,0.0,1.0); if(d.y>0.0){ vec2 q=d.xz/(1.0+d.y)/1.02*0.5+0.5; vec2 e=0.8/vec2(textureSize(dome,0)); vec4 k=(textureLod(dome,q+e,0.0)+textureLod(dome,q-e,0.0)+textureLod(dome,q+vec2(e.x,-e.y),0.0)+textureLod(dome,q+vec2(-e.x,e.y),0.0))*0.25; c=mix(vec4(0.0,0.0,0.0,1.0),k,smoothstep(0.004,0.035,d.y)); }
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
				vec3 A=vec3(0.0); for(int i=0;i<26;i++){ float hh=1.0+float(i)*0.040; vec2 p=d.xz/(d.y+0.12)*hh*0.40+vec2(cloud_t*0.004,3.7); float n=textureLod(noise2,p*0.045,5.0).r+0.10*textureLod(noise2,p*0.13+cloud_t*0.0006,4.0).r; float r=abs(fract(n*4.0+0.1)-0.5); float b=exp(-r*r*260.0); float ray=0.45+0.85*textureLod(noise2,vec2(p.x*0.9+p.y*0.35,n*2.0)*0.55+cloud_t*0.0011,2.0).r; float k=float(i)/26.0; A+=mix(vec3(0.05,0.95,0.40),vec3(0.42,0.10,0.80),smoothstep(0.15,1.0,k))*b*ray*exp(-k*2.6)*smoothstep(0.0,0.06,k+0.02); }
				res+=A*0.13*aurora*night*smoothstep(0.03,0.25,d.y)*clear;
			}
		}
	} else {
		if(aurora>0.0&&d.y>0.0) res+=vec3(0.06,0.5,0.28)*aurora*night*0.14*smoothstep(0.0,0.5,d.y);
		res=mix(res,ground_col*(am*0.9+lc*max(l.y,0.0)*0.45),smoothstep(0.0,-0.03,d.y));
	}
	COLOR=res*exposure;
}
