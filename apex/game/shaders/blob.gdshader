shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never,blend_mix;
uniform float k=0.85;
void fragment(){ vec2 p=abs(UV*2.0-1.0); float d=length(max(p-vec2(0.52,0.70),0.0)/vec2(0.48,0.30)); ALBEDO=vec3(0.0); ALPHA=pow(smoothstep(1.0,0.0,d),1.4)*k; }
