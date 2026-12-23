shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 ca:source_color=vec3(0.1,0.6,1.0); uniform sampler2D c_a:source_color,repeat_enable,filter_linear_mipmap; uniform sampler2D c_n:repeat_enable,filter_linear_mipmap;
void fragment(){ // UV.x around arch 0..1, UV.y metres along
	vec2 p=vec2(UV.x*24.0,UV.y); vec3 a=texture(c_a,p/2.7).rgb; float ro=0.6; float seam=smoothstep(0.03,0.0,abs(fract(p.y/6.0)-0.5)*6.0-2.94); float rib=step(abs(fract(p.y/12.0)-0.5)*12.0,0.22); float strip=step(abs(abs(UV.x-0.5)-0.17),0.006); float low=step(abs(abs(UV.x-0.5)-0.44),0.004);
	ALBEDO=mix(a*0.55,vec3(0.05),seam); ROUGHNESS=ro; float run=0.5+0.5*smoothstep(0.75,1.0,fract(p.y/72.0-g_time*0.9)); EMISSION=ca*rib*(2.2+5.0*run)+vec3(1.0,0.93,0.82)*strip*step(fract(p.y/6.0),0.6)*4.0+ca*low*3.0; }
