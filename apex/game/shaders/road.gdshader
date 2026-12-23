shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D a_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic; uniform sampler2D a_n:repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 tint:source_color=vec3(1.0); uniform vec3 centre_col:source_color=vec3(0.85); uniform float centre_mode=1.0; uniform float dust=0.0; uniform vec3 dust_col:source_color=vec3(0.7,0.55,0.35); uniform float track_len=4500.0; uniform float glow_lines=0.0;
varying vec3 wp; varying vec3 wn; varying vec4 col; // col: r racing-line offset/20+.5, g half width/20, b kerb-side curvature, a unused
void vertex(){ wp=VERTEX; wn=NORMAL; col=COLOR; }
float aa(float e,float x){ float f=fwidth(x)*0.8; return smoothstep(-f,f,e-x); }
void fragment(){
	float x=UV.x,s=UV.y; float hw=col.g*20.0; float dist=-VERTEX.z; float far=smoothstep(20.0,160.0,dist);
	vec2 p=vec2(x,s); vec3 al=texture(a_a,p/3.0).rgb; vec4 nr=texture(a_n,p/3.0); vec3 mac=texture(a_a,p.yx/17.0).rgb; float n1=texture(g_noise,wp.xz*0.013).r,n2=texture(g_noise,wp.xz*0.07).r,n3=texture(g_noise,p*vec2(0.09,0.008)).r;
	vec3 mean=textureLod(a_a,vec2(0.5),9.0).rgb; float ck=smoothstep(0.62,0.30,dot(al,vec3(0.33))/dot(mean,vec3(0.33))); float cz=smoothstep(0.56,0.70,texture(g_noise,wp.xz*0.0047+0.21).r+0.25*n2); al=mix(al,mean*mix(0.92,0.62,cz),ck*0.95); al*=0.86+0.28*texture(g_noise,p*0.83).r; al=mix(al,mean,far*0.7+0.12); al*=(0.75+0.5*n1)*(0.8+0.4*n3)*tint*0.74; float ro=mix(0.78,0.96,nr.z);
	// repair patches
	float pc=step(0.86,h21(floor(vec2((x+hw)/3.2,s/11.0))))*step(0.12,fract(s/11.0)); al*=mix(1.0,0.72,pc*0.7);
	// rubbered racing line + twin wheel tracks
	float ln=(col.r-0.5)*20.0; float rl=exp(-pow((x-ln)/1.5,2.0)); float tr=exp(-pow((abs(x-ln)-0.80)/0.30,2.0)); al*=1.0-0.26*rl-0.20*tr*(0.6+0.8*n3); ro=mix(ro,0.62,rl*0.5);
	float d=dust*smoothstep(hw-2.2,hw,abs(x)+n2*1.6); al=mix(al,dust_col*(0.6+0.6*n2),clamp(d,0.0,0.85));
	// markings
	float wear=smoothstep(0.22,0.52,nr.a+n2*0.5); float edge=aa(0.075,abs(abs(x)-(hw-0.32))); float dash=aa(0.06,abs(x))*step(fract(s/9.0),0.34); if(centre_mode>1.5) dash=aa(0.05,abs(abs(x)-0.11));
	float sd=min(s,track_len-s); float grid=0.0; float chk=0.0;
	if(sd<130.0){
		dash=0.0; float z=track_len-s; if(s<2.0||z<2.0){ float q=s<2.0?s:-z; chk=(mod(floor(q/0.5)+floor((x+40.0)/0.5),2.0)<0.5)?1.0:0.02; al=mix(al,vec3(chk*0.82),0.92); }
		if(z>6.0&&z<74.0){ float side=x>0.0?1.0:0.0; float k=mod(z-6.0-side*6.0,12.0); float lx=abs(abs(x)-2.8); grid=max(step(k,0.18)*step(lx,1.25),step(abs(lx-1.2),0.07)*step(k,2.2)); }
	}
	float mk=clamp(max(max(edge,dash),grid)*mix(0.55,0.95,wear),0.0,1.0); vec3 mc=mix(vec3(0.80),centre_col*0.85,dash); al=mix(al,mc,mk); ro=mix(ro,0.55,mk);
	vec3 up=vec3((nr.x-0.5)*2.0,0.0,(nr.y-0.5)*-2.0)*(1.0-far*0.8)*(1.0-mk*0.6)*(1.0-ck*0.8)*(1.0-0.5*smoothstep(4.0,22.0,dist));
	// water: film everywhere, puddles in ruts and low spots
	float rut=tr*0.20; float low=n1*0.55+n2*0.30+rut+(0.5-nr.a)*0.30; float pd=smoothstep(0.62,0.72,low+g_puddle*0.34)*g_puddle; float film=g_wet;
	al*=mix(1.0,0.46,film); ro=mix(ro,0.24+0.18*nr.a,film*0.92); ro=mix(ro,0.02,pd); al*=mix(1.0,0.62,pd); up*=mix(1.0,0.35,film)*(1.0-pd);
	if(g_rain>0.01&&dist<45.0){ vec2 r=ripples(wp.xz)*(1.0-dist/45.0); up+=vec3(r.x,0.0,r.y)*(0.10+0.32*pd)*film; }
	vec3 N=normalize(normalize(wn)+up*0.9); ALBEDO=al; NORMAL=normalize((VIEW_MATRIX*vec4(N,0.0)).xyz); ROUGHNESS=clamp(ro,0.02,1.0); SPECULAR=mix(0.35,0.55,film); AO=mix(0.75,1.0,smoothstep(0.1,0.5,nr.a));
	if(glow_lines>0.0) EMISSION=vec3(0.1,0.7,1.0)*edge*glow_lines*g_night*1.6;
}
