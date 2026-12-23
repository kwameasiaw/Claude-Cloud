shader_type spatial;
render_mode unshaded,blend_add,shadows_disabled,depth_draw_always;
uniform vec3 col:source_color=vec3(0.2,0.8,1.0);
void fragment(){ float f=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.0); ALBEDO=col*(0.05+0.8*f); ALPHA=0.5; }
