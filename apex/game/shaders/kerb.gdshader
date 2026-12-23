shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
// painted concrete kerb: chipped paint, tyre rubber and grime. COLOR = paint (linear)
varying vec3 wp; varying vec3 wn;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=NORMAL; }
void fragment(){
	float a=texture(g_noise,wp.xz*0.9).r,b=texture(g_noise,wp.xz*0.17+0.3).r,c=texture(g_noise,wp.xz*3.7).r; vec3 al=COLOR.rgb*mix(0.80,1.08,b); float chip=smoothstep(0.60,0.70,a*0.6+c*0.45); al=mix(al,vec3(0.24,0.235,0.22)*(0.7+0.6*c),chip*0.8); al*=mix(1.0,0.45,smoothstep(0.46,0.74,b*0.6+a*0.4)); al=mix(al,al*vec3(0.85,0.82,0.76),0.5);
	ALBEDO=al*mix(1.0,0.62,g_wet); ROUGHNESS=mix(mix(0.62,0.92,chip),0.16,g_wet); SPECULAR=0.45; NORMAL=normalize((VIEW_MATRIX*vec4(normalize(wn+vec3(a-0.5,0.0,c-0.5)*0.25),0.0)).xyz);
}
