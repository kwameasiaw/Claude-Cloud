shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_schlick_ggx,shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tex:source_color,filter_linear_mipmap,repeat_disable; uniform vec3 tint:source_color=vec3(1.0); uniform float fade=85.0; 
varying float rnd; varying float k; varying vec3 vn;
void vertex(){ vec3 w=MODEL_MATRIX[3].xyz; rnd=h21(floor(w.xz*7.0)); float h=1.0-UV.y; float d=distance(CAMERA_POSITION_WORLD,w); VERTEX*=smoothstep(fade,fade*0.65,d); VERTEX.xz+=h*h*vec2(sin(g_time*2.0+w.x*0.4+w.z*0.2),cos(g_time*1.7+w.z*0.45))*0.09*g_wind; k=h; vn=(VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz; }
void fragment(){ vec4 t=texture(tex,UV); if(t.a<0.4) discard; vec3 c=t.rgb*tint*(0.45+0.65*k)*mix(vec3(0.8,0.85,0.7),vec3(1.15,1.05,0.95),rnd); ALBEDO=c*mix(1.0,0.65,g_wet); NORMAL=normalize(vn); ROUGHNESS=mix(0.8,0.4,g_wet); SPECULAR=0.2; BACKLIGHT=c*0.5; }
