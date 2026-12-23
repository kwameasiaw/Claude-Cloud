shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/ground.gdshaderinc"
uniform sampler2D height:filter_nearest,repeat_disable; uniform sampler2D nmap:filter_linear_mipmap,repeat_disable;
uniform float cell=2.0; uniform float hr=900.0; uniform float hb=-60.0; uniform int hn=2048;
varying vec3 wp;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX.x,0.0,VERTEX.z,1.0)).xyz; ivec2 t=clamp(ivec2(round((w.xz+world_size*0.5)/cell)),ivec2(0),ivec2(hn-1));
	vec2 e=texelFetch(height,t,0).rg; float h=(e.r*255.0+e.g*65280.0)/65535.0*hr+hb; w.y=h+VERTEX.y; wp=w; VERTEX=vec3(VERTEX.x,w.y,VERTEX.z); NORMAL=vec3(0.0,1.0,0.0);
}
void fragment(){
	vec2 uv=(wp.xz+world_size*0.5)/world_size; vec3 nt=texture(nmap,uv).rgb; vec2 q=(nt.xy-0.5)*2.0; vec3 N=vec3(q.x,sqrt(max(0.02,1.0-dot(q,q))),q.y);
	vec3 al,no,em; float ro,ao; ground(wp,N,-VERTEX.z,al,no,ro,ao,em);
	ALBEDO=al; NORMAL=normalize((VIEW_MATRIX*vec4(no,0.0)).xyz); ROUGHNESS=ro; AO=ao*nt.b; AO_LIGHT_AFFECT=0.35; SPECULAR=0.35; EMISSION=em;
}
