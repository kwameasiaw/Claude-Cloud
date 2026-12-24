shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tex:source_color,filter_linear_mipmap_anisotropic,repeat_disable; uniform vec3 tint:source_color=vec3(1.0); uniform float trans=0.5; uniform float snow=0.0; uniform float cov=0.28;
varying vec3 vn; varying float rnd; varying vec3 wn;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz; rnd=h21(floor(w.xz*3.1)); float s=COLOR.g; float t=g_time; float g=g_wind;
	vec3 o=vec3(sin(t*1.1+w.x*0.07+w.z*0.05)*0.12*VERTEX.y*0.12+sin(t*3.1+VERTEX.x*1.7+VERTEX.y*2.1)*0.055,sin(t*2.7+VERTEX.z*2.3)*0.04,cos(t*0.9+w.z*0.06)*0.10*VERTEX.y*0.12+cos(t*3.7+VERTEX.z*1.9)*0.05)*s*g*2.0; VERTEX+=o; vn=(MODELVIEW_NORMAL_MATRIX*NORMAL); wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);
}
void fragment(){
	vec4 t=texture(tex,UV); vec2 ts=vec2(textureSize(tex,0)); vec2 dx=dFdx(UV)*ts,dy=dFdy(UV)*ts; float lod=0.5*log2(max(max(dot(dx,dx),dot(dy,dy)),1.0)); float a=t.a*(1.0+max(lod,0.0)*cov); vec2 nu=UV*1.7+vec2(rnd,rnd*0.37); float nz=texture(g_noise,nu).r,nf=texture(g_noise,nu*3.1).r; float fz=clamp(lod*0.5,0.0,1.0)*step(0.1,cov); float edge=0.0; if(cov>0.2){ vec3 fn=normalize(cross(dFdx(VERTEX),dFdy(VERTEX))); edge=1.0-smoothstep(0.12,0.52,abs(dot(fn,normalize(VERTEX)))); } if(a<0.45+fz*(nf-0.42)*1.1+edge*(0.35+1.3*nf)) discard; // cards dissolve as they turn edge-on: no slivers
	vec3 mean=textureLod(tex,vec2(0.5,0.45),6.0).rgb; t.rgb=max(t.rgb,mean*0.55); t.rgb=mix(t.rgb,mean,clamp(lod*0.10,0.0,0.25)); // no black rims round leaf clumps, softer with distance
	vec3 c=t.rgb*tint*mix(vec3(0.82,0.86,0.75),vec3(1.12,1.08,0.95),rnd); c*=mix(COLOR.r,1.0,0.22); c=mix(c,vec3(0.85,0.9,0.96),snow*smoothstep(0.1,0.7,wn.y)*0.85);
	c*=0.56+0.72*clamp(wn.y*0.5+0.5,0.0,1.0); c*=mix(1.0,0.45+1.1*smoothstep(0.25,0.75,nz*0.55+nf*0.45),0.85); c=mix(vec3(dot(c,vec3(0.30,0.59,0.11))),c,0.84)*0.90; ALBEDO=c*mix(1.0,0.72,g_wet); NORMAL=normalize(vn); ROUGHNESS=mix(0.72,0.40,g_wet); SPECULAR=0.25; AO=COLOR.r; AO_LIGHT_AFFECT=0.35; BACKLIGHT=c*trans*vec3(1.1,1.15,0.6);
}
void light(){ // crown lit as one soft volume: wrapped sun, half-strength self-shadow (hard card shadows look like paper), glow through leaves
	float nl=dot(NORMAL,LIGHT); float w=clamp((nl+0.6)/1.6,0.0,1.0); float at=LIGHT_IS_DIRECTIONAL?mix(0.40,1.0,ATTENUATION):ATTENUATION; float th=pow(clamp(dot(-VIEW,LIGHT)*0.5+0.5,0.0,1.0),3.0);
	DIFFUSE_LIGHT+=LIGHT_COLOR*at/PI*(vec3(w)+BACKLIGHT/max(ALBEDO,vec3(0.02))*(0.18*(1.0-w)+0.30*th)); SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*0.02*pow(clamp(dot(NORMAL,normalize(LIGHT+VIEW)),0.0,1.0),18.0);
}
