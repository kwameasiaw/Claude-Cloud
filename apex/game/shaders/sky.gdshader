shader_type sky;
render_mode use_half_res_pass, disable_fog;
uniform vec3 sun_dir=vec3(0.3,0.5,0.4); uniform vec3 sun_tint:source_color=vec3(1.0);
uniform vec3 moon_dir=vec3(-0.4,0.5,-0.5);
uniform float night=0.0; uniform float coverage=0.4; uniform float storm=0.0; uniform float cloud_t=0.0;
uniform float haze=1.0; uniform vec3 haze_tint:source_color=vec3(1.0); uniform float aurora=0.0; uniform vec3 city_glow:source_color=vec3(0.0);
uniform int steps=14; uniform float exposure=1.0; uniform vec3 ground_col:source_color=vec3(0.12,0.12,0.11);
uniform sampler3D vol:repeat_enable,filter_linear; uniform sampler2D noise2:repeat_enable,filter_linear_mipmap;
const vec3 BR=vec3(5.8e-6,13.5e-6,33.1e-6);
float depthR(float mu,float H){ // approximate optical depth from the ground
	float a=max(mu,-0.06); return H/(a+0.15*pow(max(93.885-degrees(acos(clamp(a,-1.0,1.0))),0.6),-1.253)+0.012);
}
vec3 atmos(vec3 d,vec3 s){
	float mu=max(d.y,0.0); float cs=dot(d,s); vec3 bm=vec3(4.0e-6*haze);
	float dv=depthR(mu,8400.0), dvm=depthR(mu,1250.0);
	float sy=s.y; vec3 sunT=exp(-(BR*depthR(sy,8400.0)*0.85+bm*1.1*depthR(sy,1250.0)))*smoothstep(-0.16,0.02,sy);
	vec3 ext=BR*dv+bm*1.1*dvm; vec3 T=exp(-ext);
	float pr=0.0597*(1.0+cs*cs); float g=0.78; float pm=0.1194*((1.0-g*g)*(1.0+cs*cs))/((2.0+g*g)*pow(max(1.0+g*g-2.0*g*cs,1e-4),1.5));
	vec3 L=(BR*dv*pr+bm*dvm*pm)/max(ext,vec3(1e-6))*(1.0-T);
	// multiple-scattering fill keeps the zenith blue and dusk violet
	vec3 ms=mix(vec3(0.16,0.27,0.52),vec3(0.42,0.24,0.34),smoothstep(0.25,-0.05,sy))*(1.0-exp(-BR*dv*0.9))*0.085*smoothstep(-0.22,0.25,sy);
	return (L*sunT*sun_tint*24.0*0.9+ms*2.2)*haze_tint;
}
float dens(vec3 p,bool hi){
	vec3 q=p*vec3(0.00021,0.00034,0.00021)+vec3(cloud_t*0.0035,0.0,cloud_t*0.0012);
	float w=texture(noise2,p.xz*0.000032+cloud_t*0.0002).r; vec4 n=textureLod(vol,q,0.0);
	float h=clamp((p.y-1400.0)/2100.0,0.0,1.0); float env=smoothstep(0.0,0.16,h)*smoothstep(1.0,0.35,h);
	float cov=mix(0.30,1.02,coverage)+0.34*(w-0.5); float d=n.r*env-(1.0-cov)*0.92;
	if(hi&&d>0.0){ vec4 m=textureLod(vol,q*4.3,0.0); d-=(1.0-m.g)*0.16*(1.0-clamp(d*2.0,0.0,1.0)); }
	return clamp(d*3.2,0.0,1.0);
}
vec4 clouds(vec3 d,vec3 l,vec3 lcol,vec3 amb,vec2 px){
	if(d.y<0.012) return vec4(0.0,0.0,0.0,1.0);
	float t0=1400.0/d.y,t1=3500.0/d.y; if(t0>60000.0) return vec4(0.0,0.0,0.0,1.0); t1=min(t1,t0+14000.0);
	float st=(t1-t0)/float(steps); float t=t0+st*fract(52.98*fract(dot(px,vec2(0.0671,0.00584)))); float T=1.0; vec3 C=vec3(0.0); float cs=dot(d,l);
	float ph=mix(0.55+0.45*cs*cs,2.6*pow(max(cs,0.0),14.0),0.35)+0.25;
	for(int i=0;i<steps;i++){
		vec3 p=d*t; float a=dens(p,true);
		if(a>0.003){
			float ld=0.0; for(int k=1;k<=4;k++) ld+=dens(p+l*float(k*k)*70.0,false)*float(k)*0.55;
			float h=clamp((p.y-1400.0)/2100.0,0.0,1.0); float be=exp(-ld*1.5)+0.22*exp(-ld*0.35); float pw=1.0-exp(-a*9.0);
			vec3 S=lcol*be*mix(1.0,pw,0.45)*ph+amb*(0.40+0.75*h); float dt=exp(-a*st*0.0052); C+=T*S*(1.0-dt); T*=dt; if(T<0.02) break;
		}
		t+=st;
	}
	float f=smoothstep(60000.0,9000.0,t0); return vec4(C*f,mix(1.0,T,f));
}
void sky(){
	vec3 d=EYEDIR; vec3 s=normalize(sun_dir); float day=smoothstep(-0.12,0.12,s.y);
	vec3 sunT=exp(-(BR*depthR(s.y,8400.0)*0.8+vec3(4.0e-6*haze)*depthR(s.y,1250.0)))*smoothstep(-0.12,0.03,s.y);
	vec3 res;
	if(AT_HALF_RES_PASS||AT_CUBEMAP_PASS){
		vec3 a=atmos(d,s); a+=vec3(0.0035,0.0060,0.013)*night*(0.55+0.45*(1.0-max(d.y,0.0)));
		a+=city_glow*night*exp(-max(d.y,0.0)*5.5)*0.35;
		vec3 zen=atmos(vec3(0.0,1.0,0.0),s)+atmos(normalize(vec3(-s.x,0.35,-s.z)),s)*0.5; vec3 l=s.y>-0.04?normalize(vec3(s.x,max(s.y,0.04),s.z)):normalize(moon_dir);
		vec3 lc=sunT*sun_tint*3.6+vec3(0.010,0.013,0.020)*night; vec3 am=zen*0.75+vec3(0.0016,0.0022,0.0036)*night+city_glow*night*0.05;
		float dk=mix(1.0,0.34,storm);
		if(AT_CUBEMAP_PASS){
			float n=texture(noise2,d.xz/max(d.y+0.12,0.08)*0.055+cloud_t*0.0009).r; float c=smoothstep(1.0-coverage*0.85,1.25-coverage*0.55,n+0.25)*smoothstep(0.0,0.2,d.y);
			vec3 cc=(lc*0.30+am*0.75)*dk; res=mix(a*mix(1.0,0.5,storm),cc,c*0.92);
		} else {
			vec4 c=clouds(d,l,lc*dk,am*dk,floor(SCREEN_UV*2048.0)); vec3 hz=a*mix(1.0,0.55,storm); res=hz*c.a+c.rgb*mix(vec3(1.0),hz/max(max(hz.r,max(hz.g,hz.b)),0.001),0.25);
		}
		ALPHA=1.0;
		if(AT_CUBEMAP_PASS){
			if(aurora>0.0&&d.y>0.0) res+=vec3(0.06,0.5,0.28)*aurora*night*0.10*smoothstep(0.0,0.5,d.y);
			res=mix(res,ground_col*(am*0.9+lc*max(s.y,0.0)*0.45),smoothstep(0.0,-0.03,d.y));
		}
	} else {
		res=HALF_RES_COLOR.rgb; float clear=clamp(1.0-coverage*0.9,0.0,1.0)*(1.0-storm);
		float cs=dot(d,s); float disc=smoothstep(0.99988,0.99996,cs); float occ=1.0; if(d.y>0.012) occ=1.0-clamp(dens(d*(2000.0/d.y),false)*2.2,0.0,1.0);
		res+=sunT*sun_tint*(disc*420.0*occ+pow(max(cs,0.0),900.0)*5.0*occ*(1.0-storm)+pow(max(cs,0.0),60.0)*0.35*(1.0-storm*0.9));
		if(night>0.02&&d.y>0.0){
			vec3 m=normalize(moon_dir); float mc=dot(d,m); float md=smoothstep(0.99985,0.99990,mc); vec3 mu=normalize(cross(m,vec3(0.0,1.0,0.0))); vec2 mp=vec2(dot(d,mu),dot(d,cross(mu,m)))*70.0;
			res+=vec3(1.0,0.95,0.86)*night*occ*(md*(0.75+0.5*texture(noise2,mp*0.35).r)*1.6+pow(max(mc,0.0),700.0)*0.05+pow(max(mc,0.0),40.0)*0.006);
			vec3 g=d*190.0; vec3 id=floor(g); vec3 f=fract(g)-0.5; float h=fract(sin(dot(id,vec3(12.99,78.23,45.16)))*43758.5); float st=step(0.985,h)*smoothstep(0.32,0.0,length(f))*(0.3+0.7*fract(h*917.0));
			float mw=pow(max(1.0-abs(dot(d,normalize(vec3(0.6,0.35,-0.7)))),0.0),6.0); res+=(vec3(0.85,0.92,1.0)*st*1.1+vec3(0.010,0.010,0.015)*mw*texture(noise2,d.xz*1.5).r)*night*clear*occ*smoothstep(0.0,0.25,d.y);
			if(aurora>0.01){
				vec3 A=vec3(0.0); for(int i=0;i<18;i++){ float hh=1.0+float(i)*0.085; vec2 p=d.xz/(d.y+0.10)*hh*0.42; float n=texture(noise2,p*0.16+vec2(cloud_t*0.0012,0.0)).r; float r=abs(n-0.5-0.05*sin(p.x*3.0+cloud_t*0.05)); float b=smoothstep(0.045,0.0,r); float k=float(i)/18.0; A+=mix(vec3(0.05,0.95,0.38),vec3(0.45,0.12,0.75),k*k)*b*exp(-k*2.2); }
				res+=A*0.075*aurora*night*smoothstep(0.03,0.25,d.y)*(1.0-storm)*clear;
			}
		}
		res=mix(res,HALF_RES_COLOR.rgb,0.0);
	}
	COLOR=res*exposure;
}
