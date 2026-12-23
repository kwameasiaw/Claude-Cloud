shader_type spatial;
render_mode cull_back;
#include "res://shaders/common.gdshaderinc"
// boulders: triplanar scan + normal map in object space, crevice shading from the mesh, moss / sand / snow settling on top
uniform sampler2D tex_a:source_color,repeat_enable,filter_linear_mipmap_anisotropic; uniform sampler2D tex_n:repeat_enable,filter_linear_mipmap; uniform vec3 tint:source_color=vec3(1.0); uniform vec3 top:source_color=vec3(0.16,0.19,0.07); uniform float topk=0.5;
varying vec3 wp; varying vec3 wn; varying vec3 op; varying vec3 on; varying float hh; varying flat float sd;
void vertex(){ vec3 o=MODEL_MATRIX[3].xyz; float s=length(MODEL_MATRIX[1].xyz); op=VERTEX*s; on=NORMAL; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); hh=VERTEX.y; sd=h21(floor(o.xz*2.3)); }
void fragment(){
	float dist=-VERTEX.z; vec3 b=pow(abs(on),vec3(4.0)); b/=b.x+b.y+b.z; vec3 q=op*0.42+sd*9.0; vec3 a=texture(tex_a,q.zy).rgb*b.x+texture(tex_a,q.xz).rgb*b.y+texture(tex_a,q.xy).rgb*b.z; vec3 a2=texture(tex_a,q.zy*0.23).rgb*b.x+texture(tex_a,q.xz*0.23).rgb*b.y+texture(tex_a,q.xy*0.23).rgb*b.z;
	vec4 x=texture(tex_n,q.zy),y=texture(tex_n,q.xz),z=texture(tex_n,q.xy); vec3 d=vec3(0.0,(x.y-0.5)*-2.0,(x.x-0.5)*2.0)*b.x+vec3((y.x-0.5)*2.0,0.0,(y.y-0.5)*-2.0)*b.y+vec3((z.x-0.5)*2.0,(z.y-0.5)*-2.0,0.0)*b.z; float h=x.a*b.x+y.a*b.y+z.a*b.z;
	vec3 N=normalize(on+d*1.15*(1.0-smoothstep(40.0,140.0,dist))); vec3 W=normalize((MODEL_MATRIX*vec4(N,0.0)).xyz); float n=texture(g_noise,wp.xz*0.35+wp.y*0.2).r; vec3 al=mix(a,a*a2*2.4,0.5)*tint*(0.78+0.44*sd); al*=0.80+0.45*n;
	float t=topk*smoothstep(0.45,0.80,W.y+0.55*(n-0.5)+0.3*(h-0.5)); al=mix(al,top*(0.65+0.7*n),t); float ro=mix(0.86,0.95,t); al*=mix(0.52,1.0,smoothstep(-0.45,0.10,hh+0.2*(n-0.5)));
	al*=mix(1.0,0.55,g_wet); ro=mix(ro,0.38,g_wet*0.8); ALBEDO=al*(0.45+0.55*COLOR.r); AO=COLOR.r*mix(0.7,1.0,smoothstep(0.1,0.6,h)); AO_LIGHT_AFFECT=0.35; ROUGHNESS=ro; SPECULAR=0.4; NORMAL=normalize((VIEW_MATRIX*vec4(W,0.0)).xyz);
}
