shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,blend_mix,depth_draw_never;
uniform float strength=1.0; uniform vec3 col:source_color=vec3(0.75,0.8,0.86); uniform float bright=0.4;
void fragment(){ float a=smoothstep(0.5,0.0,abs(UV.x-0.5))*smoothstep(0.0,0.3,UV.y)*smoothstep(1.0,0.6,UV.y); ALBEDO=col*bright; ALPHA=a*0.20*strength; }
