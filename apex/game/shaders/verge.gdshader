shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/ground.gdshaderinc"
varying vec3 wp; varying vec3 wn;
void vertex(){ wp=VERTEX; wn=NORMAL; }
void fragment(){ vec3 al,no,em; float ro,ao; ground(wp,normalize(wn),-VERTEX.z,al,no,ro,ao,em); ALBEDO=al; NORMAL=normalize((VIEW_MATRIX*vec4(no,0.0)).xyz); ROUGHNESS=ro; AO=ao; AO_LIGHT_AFFECT=0.35; SPECULAR=0.35; EMISSION=em; }
