shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tex:source_color,filter_linear_mipmap_anisotropic,repeat_disable; uniform vec4 box; uniform float row=0.0;
varying vec2 q;
void vertex(){ q=vec2((VERTEX.x-box.x)/box.z,1.0-(VERTEX.y-box.y)/box.w); }
void fragment(){ ALBEDO=texture(tex,vec2(clamp(q.x,0.005,0.995),(row+clamp(q.y,0.02,0.98))/5.0)).rgb*0.85; ROUGHNESS=0.38; EMISSION=ALBEDO*g_night*0.25; }
