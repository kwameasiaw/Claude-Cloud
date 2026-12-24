#include "res://shaders/common.gdshaderinc"
uniform sampler2D splat:filter_linear_mipmap,repeat_disable; uniform float world_size=4096.0;
uniform sampler2D a_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic; uniform sampler2D a_n:repeat_enable,filter_linear_mipmap;
uniform sampler2D b_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic; uniform sampler2D b_n:repeat_enable,filter_linear_mipmap;
uniform sampler2D r_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic; uniform sampler2D r_n:repeat_enable,filter_linear_mipmap;
uniform sampler2D s_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic; uniform sampler2D s_n:repeat_enable,filter_linear_mipmap;
uniform vec4 scales=vec4(2.5,2.5,6.0,2.0); uniform vec3 tint_a:source_color=vec3(1.0); uniform vec3 tint_b:source_color=vec3(1.0); uniform vec3 tint_r:source_color=vec3(1.0); uniform vec3 tint_s:source_color=vec3(1.0); uniform float ripple=0.0;
uniform float sea=-1000.0; uniform float lava_glow=0.0; uniform float sparkle=0.0; uniform float scrub=0.0;
void two(sampler2D ta,sampler2D tn,vec2 p,float sc,float far,out vec3 al,out vec4 nr){
	vec3 x=texture(ta,p/sc).rgb; vec3 y=texture(ta,p.yx/(sc*4.7)+0.37).rgb; nr=texture(tn,p/sc);
	al=mix(x*(0.55+0.45*y/max(vec3(0.02),textureLod(ta,vec2(0.5),9.0).rgb)),y,far*0.6); nr.xy=mix(nr.xy,vec2(0.5),far*0.7);
}
void ground(vec3 wp,vec3 N,float dist,out vec3 al,out vec3 no,out float ro,out float ao,out vec3 em){
	vec2 uv=(wp.xz+world_size*0.5)/world_size; vec3 sp=texture(splat,uv).rgb; float far=smoothstep(25.0,260.0,dist);
	float n1=texture(g_noise,wp.xz*0.0061).r,n2=texture(g_noise,wp.xz*0.043+0.3).r; em=vec3(0.0);
	vec3 aa,ab; vec4 na,nb; two(a_a,a_n,wp.xz,scales.x,far,aa,na); two(b_a,b_n,wp.xz,scales.y,far,ab,nb); aa*=tint_a; ab*=tint_b;
	float w=smoothstep(0.35,0.65,sp.r+(nb.a-na.a)*0.35+(n2-0.5)*0.4); al=mix(aa,ab,w); vec4 nr=mix(na,nb,w); if(ripple>0.0) al=mix(textureLod(a_a,vec2(0.5),9.0).rgb*mix(tint_a,tint_b,w)*(0.93+0.14*n1),al,0.30); float fine=texture(g_noise,wp.xz*0.61).r,mid=texture(g_noise,wp.zx*0.137+0.4).r; al*=mix(vec3(1.0),mix(vec3(0.62,0.66,0.60),vec3(1.30,1.22,1.12),smoothstep(0.25,0.75,fine*0.5+mid*0.5)),1.0-ripple*0.78); al=mix(al,vec3(dot(al,vec3(0.32,0.56,0.12)))*vec3(1.16,1.03,0.66),(0.42-0.34*ripple)*smoothstep(0.52,0.74,mid*0.55+n1*0.45)); vec3 up=vec3((nr.x-0.5)*2.0,0.0,(nr.y-0.5)*-2.0)*(1.0-0.6*min(ripple,1.0));
	if(ripple>0.0){ float ph=wp.x*2.1+wp.z*3.4+(n2-0.5)*9.0+(n1-0.5)*22.0; float am=(1.0-smoothstep(20.0,120.0,dist))*ripple; up+=vec3(0.52,0.0,0.85)*cos(ph)*0.22*am; al*=1.0+0.07*sin(ph)*am; }
	if(ripple<0.5&&scrub>0.0){ // turf stands in clumps: relief the sun can pick out, where blades are too far off to draw
		vec2 tp=wp.xz*0.115; const float te=0.010; float t0=texture(g_noise,tp).r; vec2 tg=vec2(texture(g_noise,tp+vec2(te,0.0)).r-t0,texture(g_noise,tp+vec2(0.0,te)).r-t0); float tk=smoothstep(6.0,40.0,dist)*(1.0-smoothstep(220.0,520.0,dist)); float t2=texture(g_noise,tp*3.7+0.3).r; up-=vec3(tg.x,0.0,tg.y)*2.6*tk; al*=mix(1.0,0.84+0.32*smoothstep(0.25,0.75,t0*0.5+t2*0.5),tk); }
	float s=smoothstep(0.35,0.65,sp.b+(n2-0.5)*0.5); if(s>0.01){ vec3 x=texture(s_a,wp.xz/scales.w).rgb*tint_s; vec4 y=texture(s_n,wp.xz/scales.w); al=mix(al,x,s); nr=mix(nr,y,s); up=mix(up,vec3((y.x-0.5)*2.0,0.0,(y.y-0.5)*-2.0),s); }
	float r=smoothstep(0.30,0.62,sp.g+(n2-0.5)*0.35);
	if(r>0.01){
		vec3 bw=pow(abs(N),vec3(5.0)); bw/=bw.x+bw.y+bw.z; float q=scales.z;
		vec3 ra=texture(r_a,wp.zy/q).rgb*bw.x+texture(r_a,wp.xz/q).rgb*bw.y+texture(r_a,wp.xy/q).rgb*bw.z; vec3 rb=texture(r_a,wp.zy/(q*5.3)).rgb*bw.x+texture(r_a,wp.xz/(q*5.3)).rgb*bw.y+texture(r_a,wp.xy/(q*5.3)).rgb*bw.z;
		vec4 rx=texture(r_n,wp.zy/q),ry=texture(r_n,wp.xz/q),rz=texture(r_n,wp.xy/q); vec4 rm=rx*bw.x+ry*bw.y+rz*bw.z;
		vec3 rn=vec3(0.0,(rx.y-0.5)*-2.0,(rx.x-0.5)*2.0)*bw.x+vec3((ry.x-0.5)*2.0,0.0,(ry.y-0.5)*-2.0)*bw.y+vec3((rz.x-0.5)*2.0,(rz.y-0.5)*-2.0,0.0)*bw.z;
		vec3 rc=mix(ra*(0.5+1.3*rb/max(vec3(0.05),textureLod(r_a,vec2(0.5),9.0).rgb)*0.4),rb,far*0.5)*tint_r; al=mix(al,rc,r); up=mix(up,rn*1.2,r); nr=mix(nr,rm,r);
	}
	if(scrub>0.0){ float sf=smoothstep(45.0,170.0,dist); if(sf>0.0){ float d1=texture(g_noise,wp.xz*0.021+0.7).r,d2=texture(g_noise,wp.xz*0.0083+0.2).r,d3=texture(g_noise,wp.xz*0.074).r; float sk=smoothstep(0.50,0.60,d1*0.5+d2*0.3+d3*0.35); al=mix(al,vec3(0.030,0.045,0.016)*(0.6+1.1*d3),sk*sf*scrub*0.85*(1.0-r*0.5)*(1.0-s)); } }
	al*=0.72+0.56*n1; no=normalize(N+up*mix(1.0,0.25,far)); ro=clamp(mix(0.62,1.0,nr.z),0.45,1.0); ao=mix(0.6,1.0,smoothstep(0.1,0.6,nr.a));
	float shore=smoothstep(sea+2.2,sea+0.3,wp.y); float wt=max(g_wet*(1.0-r*0.4),shore); al*=mix(1.0,0.55,wt); ro=mix(ro,0.38,wt*0.75);
	float pd=g_puddle*smoothstep(0.52,0.66,n2+(0.5-nr.a)*0.4)*smoothstep(0.96,0.995,N.y)*(1.0-r); ro=mix(ro,0.04,pd); no=normalize(mix(no,vec3(0.0,1.0,0.0),pd)); al*=mix(1.0,0.6,pd);
	if(lava_glow>0.0){ float c=smoothstep(0.30,0.05,nr.a)*smoothstep(0.62,0.80,n1)*r; em=vec3(6.0,1.1,0.12)*c*lava_glow; }
	if(sparkle>0.0){ float k=step(0.997,h21(floor(wp.xz*90.0)))*(1.0-far); ro=mix(ro,0.15,k*sparkle); }
}
