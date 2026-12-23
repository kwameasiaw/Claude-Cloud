shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,shadows_disabled,depth_draw_never;
void fragment(){ float k=fract((UV.y-abs(UV.x)*1.6)/2.6); float d=-VERTEX.z; ALBEDO=COLOR.rgb*1.5; ALPHA=step(k,0.45)*0.62*smoothstep(3.0,8.0,d)*smoothstep(150.0,60.0,d); }
