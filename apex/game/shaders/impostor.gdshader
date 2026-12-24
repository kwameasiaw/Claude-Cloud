shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled,shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tex:source_color,filter_linear_mipmap,repeat_disable; uniform vec3 tint:source_color=vec3(1.0); uniform float trans=0.4;
varying float rnd; varying vec3 vn;
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz; float s=length(MODEL_MATRIX[1].xyz); vec3 d=CAMERA_POSITION_WORLD-o; d.y=0.0; d=normalize(d); vec3 r=normalize(cross(vec3(0.0,1.0,0.0),d)); rnd=h21(floor(o.xz*3.1)); if(rnd>0.5) UV.x=1.0-UV.x;
	vec3 w=o+(r*VERTEX.x+vec3(0.0,1.0,0.0)*VERTEX.y)*s; POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(w,1.0); VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz; vec3 n=normalize(d*0.6+r*(UV.x-0.5)*1.6*(rnd>0.5?-1.0:1.0)+vec3(0.0,0.25+0.7*(1.0-UV.y),0.0)); vn=(VIEW_MATRIX*vec4(n,0.0)).xyz;
}
void fragment(){ vec4 t=texture(tex,UV); if(t.a<0.42) discard; vec3 mean=textureLod(tex,vec2(0.5,0.35),6.0).rgb; t.rgb=max(t.rgb,mean*0.62); t.rgb=mix(vec3(dot(t.rgb,vec3(0.30,0.59,0.11))),t.rgb,0.84)*0.90; ALBEDO=t.rgb*tint*mix(vec3(0.82,0.86,0.75),vec3(1.12,1.08,0.95),rnd)*mix(1.0,0.72,g_wet); NORMAL=normalize(vn); ROUGHNESS=0.9; BACKLIGHT=t.rgb*trans*tint; }
