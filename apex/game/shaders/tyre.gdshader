shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform float radius=0.35; uniform float spin=0.0; // 0 standing .. 1 a blur
varying vec3 op; varying vec3 on;
void vertex(){ op=VERTEX; on=NORMAL; }
void fragment(){
	float r=length(op.yz); float an=atan(op.y,op.z)/6.2831853; float tread=smoothstep(0.55,0.30,abs(on.x)); float d=smoothstep(9.0,2.0,-VERTEX.z); float still=1.0-smoothstep(0.05,0.5,spin);
	float ax=abs(op.x); float gr=max(smoothstep(0.006,0.004,abs(ax-0.026)),smoothstep(0.006,0.004,abs(ax-0.074))); float sip=step(fract(an*46.0+ax*3.2*sign(op.x)),0.10)*step(0.080,ax)*still; float g=max(gr,sip)*tread;
	vec3 al=mix(vec3(0.030,0.029,0.028),vec3(0.021,0.021,0.022),tread); float ro=mix(0.62,0.90,tread); al*=0.85+0.3*texture(g_noise,vec2(an*3.0,op.x*4.0)).r;
	al=mix(al,vec3(0.004),g*0.9); vec3 n=NORMAL;
	if(tread<0.5){
		float k=radius-r; float rib=smoothstep(0.0018,0.0006,abs(k-0.018))+smoothstep(0.0018,0.0006,abs(k-0.066)); al*=1.0+0.7*rib*d; 
		vec2 q=vec2(an*r*6.2831853/0.017,(k-0.030)/0.022); float seg=fract(an*2.0+0.25); if(q.y>0.0&&q.y<1.0&&seg>0.14&&seg<0.36){ vec2 c=floor(q),f=fract(q); float ch=h21(vec2(mod(c.x,64.0),3.0)); float bar=max(step(f.x,0.22),max(step(abs(f.y-0.5),0.11)*step(0.3,ch),max(step(0.82,f.y)*step(0.2,ch),step(f.y,0.18)*step(ch,0.7)))); al=mix(al,vec3(0.30),bar*step(f.x,0.72)*d*mix(0.35,1.0,still)*0.8); }
	}
	ALBEDO=al*mix(1.0,0.6,g_wet); ROUGHNESS=mix(ro,0.35,g_wet*0.8); SPECULAR=0.35; NORMAL=n; AO=1.0-0.6*g;
}
