shader_type spatial;
#include "res://shaders/common.gdshaderinc"
// small building hardware. INSTANCE_CUSTOM rgb = colour, a = kind: 0 concrete, .1 painted metal, .2 glass panel, .3 AC unit, .4 awning, .9 lit blade sign (r hue, g word, b height)
uniform sampler2D wall_a:source_color,repeat_enable,filter_linear_mipmap; uniform sampler2D signs:repeat_disable,filter_linear_mipmap_anisotropic;
varying flat vec4 cu; varying vec3 lp; varying vec3 wp; varying flat vec3 sc; varying vec3 ln;
void vertex(){ cu=INSTANCE_CUSTOM; sc=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz)); lp=VERTEX*sc; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; ln=NORMAL; }
void fragment(){
	vec3 a=abs(ln); vec2 p=a.y>0.6?wp.xz:(a.x>a.z?lp.zy:lp.xy); vec3 w=texture(wall_a,p/3.0+wp.yy*0.1).rgb; float k=cu.a; vec3 al=cu.rgb*1.6*w*(0.80+0.35*texture(g_noise,p*vec2(0.30,0.05)).r); float ro=0.82,me=0.0; vec3 e=vec3(0.0); float dist=-VERTEX.z;
	if(k>0.85){ vec3 c=0.5+0.5*cos(6.283*(cu.r+vec3(0.0,0.33,0.67))); c=mix(c,vec3(1.0,0.12,0.22),step(0.62,fract(cu.r*7.0))); float side=step(0.6,a.x); vec2 q=vec2(ln.x>0.0?0.5-lp.z/sc.z:0.5+lp.z/sc.z,(sc.y-lp.y)/sc.y); float rw=(sc.y-lp.y)/sc.z-0.2; float wd=floor(cu.g*16.0);
		float g=rw>0.0&&rw<sc.y/sc.z-0.4?textureLod(signs,vec2((wd+clamp(q.x,0.04,0.96))/16.0,fract(rw/8.0)),clamp(log2(max(fwidth(lp.y)/sc.z*64.0,0.01)),0.0,5.0)).r:0.0; float inv=step(0.55,fract(cu.g*71.0)); g=mix(g,1.0-g,inv); float fr=max(step(q.x,0.05)+step(0.95,q.x),step(q.y*sc.y,0.06)+step((1.0-q.y)*sc.y,0.06)); 
		al=vec3(0.05); ro=0.3; e=side*mix(mix(c*0.05,mix(c,vec3(1.0),0.35),g),c*0.7,clamp(fr,0.0,1.0))*mix(0.40,3.0,g_night)*mix(1.0,0.32,inv); me=0.3*(1.0-side); }
	else if(k>0.35){ float s=step(0.5,fract(lp.x/0.62)); al=mix(cu.rgb,vec3(0.78,0.75,0.68),s*0.85)*(0.8+0.3*w.r); ro=0.9; e=vec3(1.0,0.8,0.55)*al*g_night*0.35*step(ln.y,0.0); }
	else if(k>0.25){ al=cu.rgb*(0.75+0.2*w.r); if(a.z>0.6){ vec2 c=vec2(lp.x+0.12,lp.y-0.31); float r=length(c); float f=smoothstep(0.26,0.25,r); al=mix(al,vec3(0.06)+0.10*step(0.5,fract(r*40.0)),f*(1.0-smoothstep(10.0,40.0,dist)*0.4)); } ro=0.5; }
	else if(k>0.15){ al=cu.rgb*0.35; ro=0.08; me=0.4; }
	else if(k>0.05){ al=cu.rgb*(0.7+0.5*w.r); ro=0.45; me=0.35; if(a.y<0.6&&sc.y<4.0&&sc.x>1.2&&sc.z>1.0){ float fd=1.0-smoothstep(20.0,90.0,dist); al*=1.0-0.4*fd*smoothstep(0.6,1.0,fract(lp.y/0.16)); } }
	al*=mix(1.0,0.7,g_wet*step(k,0.05)); ALBEDO=al; ROUGHNESS=mix(ro,ro*0.6,g_wet); METALLIC=me; EMISSION=e; AO=ln.y<-0.5?0.45:1.0; AO_LIGHT_AFFECT=0.2;
}
