shader_type canvas_item;
render_mode blend_disabled,unshaded;
#include "res://shaders/skylib.gdshaderinc"
varying vec2 pp;
uniform vec2 off=vec2(0.0);
void vertex(){ pp=VERTEX+off; }
uniform float size=1536.0;
void fragment(){ // stereographic hemisphere: rgb = in-scattered light, a = transmittance
	vec2 q=(pp/size-0.5)*2.0*1.02; float r2=dot(q,q); vec3 d=vec3(2.0*q.x,1.0-r2,2.0*q.y)/(1.0+r2); vec4 c=vec4(0.0,0.0,0.0,1.0);
	if(r2<1.03){ d.y=max(d.y,0.0125); d=normalize(d); vec3 sunT,l,lc,am; light_env(normalize(sun_dir),sunT,l,lc,am); c=clouds(d,l,lc,am,floor(pp)); }
	COLOR=c;
}
