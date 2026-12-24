shader_type spatial;
render_mode unshaded,cull_back,blend_mix,depth_draw_never,shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D scr:hint_screen_texture,repeat_disable,filter_linear; uniform sampler2D dep:hint_depth_texture,repeat_disable,filter_nearest; uniform sampler2D a_n:repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 wn; varying vec3 wp;
void vertex(){ wn=NORMAL; wp=VERTEX; }
float dz(vec2 uv,mat4 ip){ float d=textureLod(dep,uv,0.0).r; vec4 q=ip*vec4(uv*2.0-1.0,d*2.0-1.0,1.0); return q.z/q.w; }
void fragment(){
	float dist=-VERTEX.z; vec4 nr=texture(a_n,UV/3.0); float n1=texture(g_noise,wp.xz*0.013).r,n2=texture(g_noise,wp.xz*0.07).r; float pd=smoothstep(0.62,0.72,n1*0.55+n2*0.30+(0.5-nr.a)*0.30+g_puddle*0.34)*g_puddle;
	vec2 b=(nr.xy-0.5)*mix(0.10,0.012,pd)*(1.0-smoothstep(5.0,60.0,dist)*0.8); if(g_rain>0.01&&dist<30.0) b+=ripples(wp.xz)*0.05*(1.0-dist/30.0);
	vec3 N=normalize((VIEW_MATRIX*vec4(normalize(wn+vec3(b.x,0.0,-b.y)),0.0)).xyz); vec3 V=normalize(VERTEX); vec3 R=reflect(V,N); float j=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(0.06711056,0.00583715))));
	float t=0.25+dist*0.01; float st=0.30+dist*0.022; float hit=0.0; vec2 huv=vec2(0.0); t+=st*j;
	for(int i=0;i<26;i++){
		vec3 p=VERTEX+R*t; vec4 c=PROJECTION_MATRIX*vec4(p,1.0); if(c.w<=0.01) break; vec2 uv=c.xy/c.w*0.5+0.5; if(uv.x<0.0||uv.x>1.0||uv.y>1.0||uv.y<0.0) break;
		float d=dz(uv,INV_PROJECTION_MATRIX); float df=d-p.z; if(df>0.0&&df<st*2.2+0.4){
			float a=t-st,q=t; for(int k=0;k<4;k++){ float m=(a+q)*0.5; vec3 pm=VERTEX+R*m; vec4 cm=PROJECTION_MATRIX*vec4(pm,1.0); vec2 um=cm.xy/cm.w*0.5+0.5; if(dz(um,INV_PROJECTION_MATRIX)>pm.z) q=m; else a=m; huv=um; } hit=1.0; break; }
		t+=st; st*=1.16;
	}
	float nv=clamp(dot(-V,N),0.0,1.0); float fr=0.03+0.97*pow(1.0-nv,5.0); vec2 ed=smoothstep(vec2(0.0),vec2(0.08,0.10),huv)*smoothstep(vec2(0.0),vec2(0.08,0.06),1.0-huv); float bl=mix(0.010,0.002,pd);
	vec3 col=vec3(0.0); for(int i=0;i<4;i++) col+=min(textureLod(scr,huv+vec2(0.0,(float(i)-1.5+j-0.5)*bl),0.0).rgb,vec3(6.0)); col*=0.25;
	ALBEDO=col; ALPHA=hit*ed.x*ed.y*clamp(fr*mix(1.35,1.8,pd)+0.03,0.0,0.92)*smoothstep(0.15,0.8,g_wet)*(1.0-smoothstep(120.0,200.0,dist));
}
