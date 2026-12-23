shader_type spatial;
render_mode cull_back,specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform vec3 deep:source_color=vec3(0.005,0.045,0.075); uniform vec3 shallow:source_color=vec3(0.02,0.25,0.26); uniform sampler2D dtex:hint_depth_texture,filter_nearest; uniform float amp=1.0;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
vec2 wv(vec2 p,float s,vec2 v){ float e=0.012; vec2 q=p*s+v*g_time; float a=texture(g_noise,q).r; return vec2(a-texture(g_noise,q+vec2(e,0.0)).r,a-texture(g_noise,q+vec2(0.0,e)).r); }
void fragment(){
	float dist=-VERTEX.z; float f=1.0/(1.0+dist*0.0035); vec2 g=(wv(wp.xz,0.011,vec2(0.006,0.004))*2.2+wv(wp.xz,0.047,vec2(-0.012,0.017))*1.6*f+wv(wp.xz,0.19,vec2(0.05,-0.03))*1.1*f*f)*amp*(1.0+g_rain); if(dist<60.0) g+=ripples(wp.xz)*0.08;
	vec3 N=normalize(vec3(g.x*1.6,1.0,g.y*1.6)); float dz=texture(dtex,SCREEN_UV).r; vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,dz,1.0); float th=max(0.0,-v.z/v.w-dist); float shal=exp(-th*0.16);
	float foam=smoothstep(1.8,0.0,th)*smoothstep(0.35,0.65,texture(g_noise,wp.xz*0.11+g_time*0.02).r+0.25*sin(g_time*0.7+th*3.0)); foam+=smoothstep(0.70,0.82,texture(g_noise,wp.xz*0.02+g_time*0.006).r*0.6+texture(g_noise,wp.xz*0.13).r*0.45)*0.35*f;
	ALBEDO=mix(mix(deep,shallow,shal),vec3(0.8,0.85,0.88),clamp(foam,0.0,0.9)); METALLIC=0.0; SPECULAR=0.6; ROUGHNESS=mix(mix(0.05,0.22,1.0-f),0.7,foam); NORMAL=normalize((VIEW_MATRIX*vec4(N,0.0)).xyz); ALPHA=clamp(1.0-exp(-th*0.9)+foam,0.0,1.0);
}
