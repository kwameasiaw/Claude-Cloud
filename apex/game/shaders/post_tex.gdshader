shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/post.gdshaderinc"
void fragment(){ COLOR=vec4(post(TEXTURE,UV,FRAGCOORD.xy),1.0); }
