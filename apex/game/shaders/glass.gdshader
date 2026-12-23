shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
// tinted glass with a cabin behind it: seats, wheel, dash and a helmeted driver, traced inside the car's own space
uniform float roof=1.16; uniform vec3 helmet:source_color=vec3(0.9,0.9,0.92); uniform vec3 trim:source_color=vec3(0.35,0.05,0.04); uniform float driver=1.0;
varying vec3 op; varying vec3 eye;
void vertex(){ op=VERTEX; eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz; }
float rb(vec3 p,vec3 b,float r){ vec3 q=abs(p)-b+r; return length(max(q,vec3(0.0)))+min(max(q.x,max(q.y,q.z)),0.0)-r; }
vec2 mn(vec2 a,float d,float id){ return d<a.x?vec2(d,id):a; }
vec2 cabin(vec3 p){
	float h=roof-1.16; p.y-=h*0.7; vec2 r=vec2(0.62-p.z,1.0); r=mn(r,p.y-0.30,1.0);
	vec3 q=vec3(abs(p.x)-0.36,p.y,p.z); vec3 s=q-vec3(0.0,0.64,0.36); s.z+=(s.y)*-0.28; r=mn(r,rb(s,vec3(0.235,0.30,0.075),0.06),2.0); r=mn(r,rb(q-vec3(0.0,0.93,0.43),vec3(0.13,0.075,0.05),0.045),2.0); r=mn(r,rb(q-vec3(0.0,0.37,0.08),vec3(0.24,0.09,0.27),0.06),2.0);
	r=mn(r,rb(p-vec3(0.0,0.62,-0.62),vec3(0.74,0.12,0.20),0.08),1.0); r=mn(r,rb(p-vec3(0.0,0.44,-0.1),vec3(0.10,0.10,0.5),0.04),1.0);
	vec3 w=p-vec3(-0.36,0.72,-0.27); w.yz=mat2(vec2(0.94,-0.34),vec2(0.34,0.94))*w.yz; r=mn(r,length(vec2(length(w.xy)-0.165,w.z))-0.016,3.0);
	if(driver>0.5){ r=mn(r,length((p-vec3(-0.36,0.905,0.20))*vec3(1.0,0.95,0.9))-0.135,4.0); r=mn(r,rb(p-vec3(-0.36,0.60,0.20),vec3(0.21,0.20,0.10),0.09),5.0); }
	return r;
}
void fragment(){
	float dist=-VERTEX.z; vec3 rd=normalize(op-eye); vec3 col=vec3(0.010,0.012,0.014);
	if(dist<16.0){
		float t=0.02; vec2 h=vec2(1.0,0.0); for(int i=0;i<18;i++){ h=cabin(op+rd*t); t+=h.x; if(h.x<0.004||t>2.4) break; }
		if(t<2.4){
			vec3 p=op+rd*t; float ny=(cabin(p+vec3(0.0,0.015,0.0)).x-h.x)/0.015; float l=(0.28+0.72*clamp(ny,0.0,1.0))*smoothstep(0.25,0.95,p.y);
			vec3 c=h.y<1.5?vec3(0.035):(h.y<2.5?mix(vec3(0.05),trim,step(abs(abs(p.x)-0.36),0.13)):(h.y<3.5?vec3(0.03):(h.y<4.5?helmet:vec3(0.06,0.06,0.07))));
			if(h.y>3.5&&h.y<4.5){ vec3 q=p-vec3(-0.36,0.905+(roof-1.16)*0.7,0.20); if(q.z<-0.03&&abs(q.y+0.005)<0.042) c=vec3(0.01); else if(abs(q.x)<0.022) c*=vec3(0.8,0.12,0.10); }
			col=mix(vec3(0.010,0.012,0.014),c*l*0.62,smoothstep(16.0,9.0,dist));
		}
	}
	float nv=clamp(dot(NORMAL,VIEW),0.0,1.0); ALBEDO=col*(1.0-pow(1.0-nv,4.0)); ROUGHNESS=0.025; SPECULAR=0.75; METALLIC=0.0; CLEARCOAT=0.6; CLEARCOAT_ROUGHNESS=0.02;
}
