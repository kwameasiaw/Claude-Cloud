shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scr:hint_screen_texture,filter_linear,repeat_disable;
#include "res://shaders/post.gdshaderinc"
void fragment(){ COLOR=vec4(post(scr,SCREEN_UV,FRAGCOORD.xy),1.0); }
