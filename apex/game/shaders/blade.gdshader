shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_schlick_ggx,shadows_disabled;
#include "res://shaders/common.gdshaderinc"
// real grass blades: solid geometry, no alpha test. UV = (across, up), COLOR.r = blade random, .g = 1 flower head
uniform vec3 tint:source_color=vec3(0.3,0.4,0.15); uniform vec3 dry:source_color=vec3(0.55,0.45,0.22); uniform float dryk=0.3; uniform float fade=38.0; uniform vec3 petal:source_color=vec3(0.9,0.85,0.3);
varying float rnd; varying float pat; varying float k; varying vec3 vn; varying float br; varying float fl;
void vertex(){ vec3 w=MODEL_MATRIX[3].xyz; rnd=h21(floor(w.xz*7.0)); pat=textureLod(g_noise,w.xz*0.031,0.0).r; k=UV.y; br=COLOR.r; fl=COLOR.g; float d=distance(CAMERA_POSITION_WORLD,w); VERTEX*=smoothstep(fade,fade*0.72,d+rnd*fade*0.12); vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float gu=sin(g_time*1.6+w.x*0.23+w.z*0.17)*0.6+sin(g_time*3.7+w.x*0.9+br*6.0)*0.4; VERTEX.xz+=k*k*vec2(gu,gu*0.6+0.2)*0.10*g_wind; vec3 n=normalize(mix(vec3(0.0,1.0,0.0),(MODEL_MATRIX*vec4(NORMAL,0.0)).xyz,0.35)); vn=(VIEW_MATRIX*vec4(n,0.0)).xyz; }
void fragment(){ vec3 c=mix(tint*mix(0.75,1.25,br),dry*mix(0.7,1.2,br),clamp(dryk+(pat-0.5)*1.5+(br-0.5)*0.7,0.0,1.0)); c*=mix(0.62,1.25,k); c=mix(c,petal*(0.6+0.6*br),fl); ALBEDO=c*mix(1.0,0.65,g_wet); NORMAL=normalize(vn); ROUGHNESS=mix(0.62,0.35,g_wet); SPECULAR=0.22; BACKLIGHT=c*0.55*(1.0-fl*0.5); AO=mix(0.65,1.0,k); AO_LIGHT_AFFECT=0.3; }
