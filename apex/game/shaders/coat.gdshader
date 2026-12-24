shader_type spatial;
render_mode cull_back,blend_add,depth_draw_never,specular_schlick_ggx,fog_disabled;
// the browser renderer has no clear coat, so lacquer is a second, black, mirror-smooth skin whose reflection is added on top
uniform float amount=1.0; uniform float rough=0.03;
varying vec3 op; varying float wy;
void vertex(){ op=VERTEX; wy=NORMAL.y; }
void fragment(){ float dist=-VERTEX.z; ALBEDO=vec3(0.0); METALLIC=0.0; SPECULAR=0.5*amount*smoothstep(0.16,0.42,op.y)*mix(0.45,1.0,smoothstep(-0.35,0.15,wy)); ROUGHNESS=rough; AO=mix(0.35,1.0,smoothstep(0.12,0.50,op.y)); ALPHA=1.0-smoothstep(120.0,170.0,dist); }
