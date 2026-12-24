uniform vec3 sun_dir=vec3(0.3,0.5,0.4); uniform vec3 sun_tint:source_color=vec3(1.0);
uniform vec3 moon_dir=vec3(-0.4,0.5,-0.5);
uniform float night=0.0; uniform float coverage=0.4; uniform float storm=0.0; uniform float cloud_t=0.0;
uniform float haze=1.0; uniform vec3 haze_tint:source_color=vec3(1.0); uniform vec3 city_glow:source_color=vec3(0.0);
uniform int steps=40; uniform sampler3D vol:repeat_enable,filter_linear; uniform sampler2D noise2:repeat_enable,filter_linear_mipmap;
const vec3 BR=vec3(5.8e-6,13.5e-6,33.1e-6);

float depthR(float mu,float H){ // approximate optical depth from the ground
	float a=max(mu,-0.06); return H/(a+0.15*pow(max(93.885-degrees(acos(clamp(a,-1.0,1.0))),0.6),-1.253)+0.012);
}
vec3 atmos(vec3 d,vec3 s){
	float mu=max(d.y,0.0); float cs=dot(d,s); vec3 bm=vec3(4.0e-6*haze);
	float dv=depthR(mu,8400.0), dvm=depthR(mu,1250.0);
	float sy=s.y; vec3 sunT=exp(-(BR*depthR(sy,8400.0)*0.85+bm*1.1*depthR(sy,1250.0))*mix(0.62,0.22,sqrt(mu)))*smoothstep(-0.16,0.04,sy);
	vec3 ext=BR*dv+bm*1.1*dvm; vec3 T=exp(-ext);
	float pr=0.0597*(1.0+cs*cs); float g=0.78; float pm=0.1194*((1.0-g*g)*(1.0+cs*cs))/((2.0+g*g)*pow(max(1.0+g*g-2.0*g*cs,1e-4),1.5));
	vec3 L=(BR*dv*pr+bm*dvm*pm)/max(ext,vec3(1e-6))*(1.0-T);
	// multiple-scattering fill keeps the zenith blue and dusk violet
	vec3 ms=mix(vec3(0.16,0.27,0.52),vec3(0.42,0.24,0.34),smoothstep(0.25,-0.05,sy))*(1.0-exp(-BR*dv*0.9))*mix(0.17,0.085,smoothstep(0.0,0.3,sy))*smoothstep(-0.22,0.12,sy);
	return (L*sunT*sun_tint*24.0*0.9+ms*2.2)*haze_tint;
}
float dens(vec3 p,bool hi){
	vec3 q=p*vec3(0.00021,0.00034,0.00021)+vec3(cloud_t*0.0035,0.0,cloud_t*0.0012);
	float w=texture(noise2,p.xz*0.000032+cloud_t*0.0002).r; vec4 n=textureLod(vol,q,0.0);
	float h=clamp((p.y-1400.0)/2100.0,0.0,1.0); float env=smoothstep(0.0,0.16,h)*smoothstep(1.0,0.35,h);
	float cov=mix(0.225,1.02,coverage)+(0.34-0.2*storm)*(w-0.5)+0.16*storm; float d=n.r*env-(1.0-cov)*0.92;
	if(hi&&d>0.0){ vec4 m=textureLod(vol,q*4.3,0.0); float m2=textureLod(vol,q*9.1,0.0).g; float ff=1.0-smoothstep(3500.0,11000.0,length(p)); d-=((1.0-m.g)*0.21*(0.55+0.45*ff)+0.05*(1.0-ff)+(1.0-mix(0.6,m2,ff))*0.030)*(1.0-clamp(d*1.7,0.0,1.0)); }
	return clamp(d*3.2,0.0,1.0);
}
vec4 clouds(vec3 d,vec3 l,vec3 lcol,vec3 amb,vec2 px){
	if(d.y<0.012) return vec4(0.0,0.0,0.0,1.0);
	float t0=1400.0/d.y,t1=3500.0/d.y; if(t0>60000.0) return vec4(0.0,0.0,0.0,1.0); t1=min(t1,t0+9000.0);
	float st=(t1-t0)/float(steps); vec2 pc=mod(px,2.0); float t=t0+st*0.25*(pc.x*2.0+abs(pc.x-pc.y)); // 2x2 pattern: averages out exactly under the sky's half-texel filter
	 float T=1.0; vec3 C=vec3(0.0); float cs=dot(d,l);
	float ph=mix(0.55+0.45*cs*cs,2.6*pow(max(cs,0.0),14.0),0.35)+0.25;
	for(int i=0;i<steps;i++){
		vec3 p=d*t; float a=dens(p,true);
		if(a>0.003){
			float ld=0.0; for(int k=1;k<=4;k++) ld+=dens(p+l*float(k*k)*70.0,false)*float(k)*0.55;
			float h=clamp((p.y-1400.0)/2100.0,0.0,1.0); float be=exp(-ld*1.25)+0.30*exp(-ld*0.32); float pw=1.0-exp(-a*9.0);
			vec3 S=lcol*be*mix(1.0,pw,0.45)*ph+amb*(0.62+0.60*h); float dt=exp(-a*st*0.0040); C+=T*S*(1.0-dt); T*=dt; if(T<0.02) break;
		}
		t+=st;
	}
	float f=smoothstep(60000.0,9000.0,t0); return vec4(C*f,mix(1.0,T,f));
}
void light_env(vec3 s,out vec3 sunT,out vec3 l,out vec3 lc,out vec3 am){
	sunT=exp(-(BR*depthR(s.y,8400.0)*0.8+vec3(4.0e-6*haze)*depthR(s.y,1250.0))*0.58)*smoothstep(-0.12,0.03,s.y);
	vec3 zen=atmos(vec3(0.0,1.0,0.0),s)+atmos(normalize(vec3(-s.x,0.35,-s.z)),s)*0.5; l=s.y>-0.04?normalize(vec3(s.x,max(s.y,0.04),s.z)):normalize(moon_dir);
	float dk=mix(1.0,0.34,storm); lc=(sunT*sun_tint*3.6+vec3(0.050,0.066,0.100)*night)*dk; am=(zen*0.75+vec3(0.010,0.014,0.024)*night+city_glow*night*0.09)*dk;
}
