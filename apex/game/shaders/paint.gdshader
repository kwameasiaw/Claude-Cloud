shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform vec3 paint:source_color=vec3(0.7,0.02,0.02); uniform vec3 pearl:source_color=vec3(1.0,0.3,0.1); uniform float metallic=0.55; uniform float flake=0.6; uniform float base_rough=0.32; uniform float coat=1.0; uniform float dirt=0.0; uniform vec3 dirt_col:source_color=vec3(0.45,0.38,0.30);
varying vec3 op; varying vec3 on;
void vertex(){ op=VERTEX; on=NORMAL; }
void fragment(){
	float nv=clamp(dot(NORMAL,VIEW),0.0,1.0); vec3 c=mix(pearl,paint,pow(nv,0.55)); float dist=-VERTEX.z; vec3 N=NORMAL;
	if(dist<3.6){
		vec3 q=op*620.0; vec3 id=floor(q); float h=fract(sin(dot(id,vec3(12.9898,78.233,37.719)))*43758.5453); vec3 r=vec3(h,fract(h*57.31),fract(h*113.7))*2.0-1.0; float k=flake*(1.0-smoothstep(0.9,3.6,dist));
		vec3 fn=normalize(NORMAL+r*0.30*k); c*=1.0+k*0.9*pow(clamp(dot(fn,VIEW),0.0,1.0),6.0)*(h-0.35)*0.55; N=normalize(mix(NORMAL,fn,0.18*k));
	}
	float ro=base_rough; float cr=0.03; 
	if(g_wet>0.05&&dist<14.0){ // beaded water
		vec3 bw=step(vec3(0.6),abs(on)); vec2 p=(abs(on.y)>0.6?op.xz:(abs(on.x)>0.6?op.zy:op.xy))*mix(55.0,55.0,1.0); vec2 c0=floor(p),f=fract(p)-0.5; vec2 o=(h22(c0)-0.5)*0.55; float rr=0.10+0.26*h21(c0+3.1); vec2 dd=f-o; float m=smoothstep(rr,rr*0.7,length(dd))*step(0.45,h21(c0+9.7))*g_wet*(1.0-smoothstep(6.0,14.0,dist));
		N=normalize(N+(VIEW_MATRIX*MODEL_MATRIX*vec4(dd.x,0.0,dd.y,0.0)).xyz*m*2.2); c*=1.0-0.15*m; }
	// road film: heavier low down and behind the wheels, broken up by noise; the hollows under the car see less sky
	float low=smoothstep(0.62,0.16,op.y); float ns=texture(g_noise,op.zy*0.9+op.x*0.3).r; float film=clamp(low*(0.45+1.1*ns)*dirt,0.0,0.75); c=mix(c,dirt_col*0.55,film); ro=mix(ro,0.75,film); float ct=coat*(1.0-film*0.9);
	N=normalize(N+(texture(g_noise,on.y>0.6||on.y<-0.6?op.xz*1.7:op.zy*1.7).rgb-0.5)*0.006); // the faint waviness real lacquer has
	AO=mix(0.45,1.0,smoothstep(0.10,0.46,op.y+0.25*max(on.y,0.0))); AO_LIGHT_AFFECT=0.15;
	ALBEDO=c; METALLIC=metallic*(1.0-film); ROUGHNESS=ro; SPECULAR=0.5; NORMAL=N; CLEARCOAT=ct; CLEARCOAT_ROUGHNESS=cr;
	RIM=0.0;
}
