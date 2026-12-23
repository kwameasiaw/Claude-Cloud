shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,shadows_disabled,fog_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 ca:source_color=vec3(0.1,0.6,1.0); uniform vec3 cb:source_color=vec3(1.0,0.4,0.1);
void fragment(){ vec2 p=UV*2.0-1.0; float a=atan(p.y,p.x),r=length(p); float n=texture(g_noise,vec2(a*0.3183+g_time*0.05,r*0.35-g_time*0.42)).r; float m=texture(g_noise,vec2(a*0.6366-g_time*0.08,r*0.8-g_time*0.75)).r; float s=smoothstep(0.42,0.85,n*0.65+m*0.55); vec3 c=mix(ca,cb,smoothstep(0.35,0.65,m)); float e=smoothstep(60.0,4.0,-VERTEX.z); ALBEDO=c*(s*2.4+0.18)*(0.35+0.9*e)+vec3(1.0)*pow(s,6.0)*1.6; ALPHA=clamp(0.25+s*0.75,0.0,1.0)*smoothstep(1.5,0.9,r); }
