shader_type spatial;
#include "res://shaders/common.gdshaderinc"
// headlamp interior: satin black housing with chrome projector pods, seen in depth behind the clear cover
uniform vec3 lo; uniform vec3 hi; uniform float count=2.0;
varying vec3 op; varying vec3 rd;
void vertex(){ op=VERTEX; rd=VERTEX-(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz; }
void fragment(){
	vec3 d=normalize(rd); vec3 q=op+d*0.035/max(abs(d.z),0.35); vec2 sz=max(hi.xy-lo.xy,vec2(0.01)); float w=sz.x/count; float u=(abs(q.x)-lo.x)/w; float id=clamp(floor(u),0.0,count-1.0);
	float cy=mix(lo.y,hi.y,count<1.5?0.52:mix(0.42,0.60,(id+0.5)/count)); vec2 c=vec2((u-id-0.5)*w,q.y-cy); float r=min(w,sz.y)*0.40; float l=length(c)/r;
	float ring=smoothstep(0.78,0.84,l)*smoothstep(1.04,0.98,l); float core=smoothstep(0.80,0.74,l); float rib=0.5+0.5*sin(q.y*900.0);
	vec3 al=vec3(0.016,0.017,0.019)*(0.7+0.6*rib); float me=0.2,ro=0.38; vec3 em=vec3(0.0); vec3 n=NORMAL;
	al=mix(al,vec3(0.75,0.77,0.80),ring); me=mix(me,1.0,ring); ro=mix(ro,0.12,ring);
	vec2 k=c/r; float dome=sqrt(max(0.0,1.0-min(dot(k,k)*1.5,1.0))); al=mix(al,vec3(0.05,0.06,0.075)+vec3(0.10,0.16,0.26)*pow(1.0-dome,2.0),core); ro=mix(ro,0.03,core); me=mix(me,0.0,core);
	n=normalize(n+(VIEW_MATRIX*MODEL_MATRIX*vec4(k.x*sign(op.x),k.y,0.0,0.0)).xyz*(core*0.8-ring*0.5*sin(l*30.0)));
	em=vec3(0.80,0.90,1.0)*core*(0.10+9.0*g_night)*smoothstep(0.9,0.1,l);
	ALBEDO=al; METALLIC=me; ROUGHNESS=ro; NORMAL=n; EMISSION=em; SPECULAR=0.7; CLEARCOAT=0.6*core; CLEARCOAT_ROUGHNESS=0.02;
}
