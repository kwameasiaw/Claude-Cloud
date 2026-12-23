shader_type spatial;
render_mode cull_back;
#include "res://shaders/common.gdshaderinc"
// unit box instances; INSTANCE_CUSTOM.x = seed. style: 0 Tokyo mix, 1 desert glass, 2 villa plaster, 3 wood
uniform float style=0.0; uniform sampler2D wall_a:source_color,repeat_enable,filter_linear_mipmap; uniform sampler2D signs:repeat_disable,filter_linear_mipmap_anisotropic; uniform sampler2D wall_n:repeat_enable,filter_linear_mipmap;
varying vec3 lp; varying flat vec3 sc; varying flat float sd; varying flat vec3 ln; varying flat vec3 ev;
void vertex(){ ev=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz; sc=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz)); lp=(VERTEX+vec3(0.5,0.0,0.5))*sc; sd=INSTANCE_CUSTOM.x; ln=NORMAL; }
float box01(vec2 p,vec2 b){ return step(p.x,b.x)*step(p.y,b.y); }
// a lit room behind the pane: follow the view ray to the ceiling, floor, side walls or back wall
vec3 room(vec2 p,vec2 sz,vec3 rd,float h,vec3 lc){
	float D=3.2+3.0*fract(h*7.0); float dz=max(rd.z,0.05); vec2 r=rd.xy/dz; vec2 tt=((step(vec2(0.0),r)*sz)-p)/(r+vec2(1e-4)*(step(vec2(0.0),r)*2.0-1.0)); float t=min(min(abs(tt.x),abs(tt.y)),D); vec2 q=p+r*t; float z=t/D; vec3 c;
	vec3 wc=mix(vec3(0.72,0.66,0.58),vec3(0.55,0.60,0.66),step(0.5,fract(h*5.0)));
	if(t>=D-0.001){ float fu=step(q.y,sz.y*(0.22+0.30*h21(vec2(floor(q.x/0.7),h*31.0)))); float pic=step(0.55,fract(h*11.0))*box01(abs(q-sz*vec2(0.5,0.62)),sz*vec2(0.17,0.12)); c=mix(wc*0.75,vec3(0.10,0.08,0.07),fu*0.85); c=mix(c,vec3(0.25,0.20,0.16)+0.2*fract(vec3(h*3.0,h*9.0,h*21.0)),pic); }
	else if(abs(tt.y)<abs(tt.x)) c=r.y>0.0?vec3(0.85)+2.6*step(abs(q.x/sz.x-0.5),0.16)*step(abs(fract(z*2.0)-0.5),0.30):vec3(0.24,0.18,0.13);
	else c=wc*(0.85-0.35*z);
	return c*lc*(1.0-0.45*z)*(0.55+0.45*q.y/sz.y);
}
float box(vec2 p,vec2 a,vec2 b){ vec2 f=fwidth(p)+0.0005; vec2 s=smoothstep(a-f,a+f,p)*smoothstep(b+f,b-f,p); return s.x*s.y; }
void fragment(){
	float dist=-VERTEX.z; float u=abs(ln.x)>0.5?lp.z:lp.x; float v=lp.y; float W=abs(ln.x)>0.5?sc.z:sc.x; if(ln.x>0.5||ln.z<-0.5) u=W-u; float s1=fract(sd*7.31),s2=fract(sd*31.7),s3=fract(sd*91.3); vec3 wall=texture(wall_a,vec2(u,v)/3.0).rgb; vec3 e=vec3(0.0); float ro=0.8,me=0.0; vec3 al; float dir=ln.x*1.3+ln.z*2.7;
	if(ln.y>0.5){ al=wall*0.45; ro=0.9; if(style<0.5||style>0.5&&style<1.5){ float t=box(lp.xz,vec2(0.4),sc.xz-0.4); al*=mix(1.4,0.8,t); if(sc.y>70.0&&style<0.5){ float b=smoothstep(0.7,0.2,min(length(lp.xz-vec2(0.8)),length(lp.xz-sc.xz+vec2(0.8)))); e=vec3(9.0,0.2,0.1)*b*g_night*(0.5+0.5*sin(g_time*2.0+sd*20.0)); } } }
	else if(style<1.5){
		float glass=style>0.5?1.0:step(0.52,s1); float fh=glass>0.5?3.6:3.1; float bw=glass>0.5?1.7:mix(2.2,3.6,s2); float n=max(1.0,floor(W/bw)); float cx=u/W*n; float cy=v/fh; vec2 id=floor(vec2(cx,cy)); vec2 f=fract(vec2(cx,cy)); float h=h21(id+vec2(sd*97.0+dir*13.0,sd*31.0)); float hf=h21(vec2(id.y,sd*53.0));
		vec2 a=glass>0.5?vec2(0.03,0.05):vec2(0.16,0.28),b=glass>0.5?vec2(0.97,0.90):vec2(0.84,0.86); float w=box(f,a,b); float lod=clamp(max(fwidth(cx),fwidth(cy))*1.2-0.35,0.0,1.0); w=mix(w,(b.x-a.x)*(b.y-a.y),lod);
		vec3 base=style>0.5?mix(vec3(0.62,0.56,0.46),vec3(0.42,0.46,0.50),s2):mix(mix(vec3(0.36),vec3(0.52,0.46,0.40),s2),vec3(0.20,0.21,0.23),step(0.7,s3)); al=wall*base*1.9; vec3 gl=mix(vec3(0.03,0.05,0.07),vec3(0.05,0.10,0.13),s3); al=mix(al,gl,w); ro=mix(0.75,0.06,w); me=mix(0.0,0.55,w)*mix(0.4,1.0,glass);
		float on=step(mix(0.80,0.60,s2)+0.16*step(0.7,hf),h); on=mix(on,0.26,lod); vec3 lc=mix(vec3(1.0,0.72,0.42),vec3(0.75,0.88,1.0),step(0.55,fract(h*13.0+s1)));
		float par=0.55+0.45*smoothstep(0.0,1.0,f.y); vec2 iv=vec2(cx*3.0+sd*70.0,cy*2.0); float fu=mix(texture(g_noise,iv*0.07+h).r,0.5,lod); float blind=step(1.0-0.55*fract(h*19.0),f.y)*step(0.5,fract(h*23.0)); e=lc*on*w*g_night*(0.06+0.95*pow(fract(h*37.0),2.2))*(0.35+1.1*smoothstep(0.35,0.95,f.y))*(0.35+1.3*fu)*mix(1.0,0.35,blind)*(style>0.5?0.8:1.0);
		float nr=(1.0-smoothstep(70.0,130.0,dist))*(1.0-lod);
		if(nr>0.01&&on>0.5&&w>0.01&&g_night>0.02){
			vec3 dv=lp-(ev+vec3(0.5,0.0,0.5))*sc; vec3 nn=normalize(ln); float du=abs(ln.x)>0.5?dv.z:dv.x; if(ln.x>0.5||ln.z<-0.5) du=-du; vec3 rm=room(f*vec2(W/n,fh),vec2(W/n,fh),normalize(vec3(du,dv.y,-dot(dv,nn))),h,lc);
			float mu=smoothstep(0.022,0.012,abs(fract(f.x*2.0+0.5)-0.5)*0.5)+smoothstep(0.020,0.010,abs(f.y-0.66)); vec3 ei=rm*w*g_night*(0.16+0.55*fract(h*37.0))*mix(1.0,0.30,blind)*(1.0-0.92*clamp(mu,0.0,1.0)); e=mix(e,ei,nr);
		}
		if(style<0.5){ // street level shops and neon signage
			if(v<4.2){ float sh=box(vec2(fract(u/5.5),v/4.2),vec2(0.05,0.08),vec2(0.95,0.72)); float k=h21(vec2(floor(u/5.5),sd*77.0+dir)); vec3 c=0.5+0.5*cos(6.283*(k+vec3(0.0,0.33,0.67))); al=mix(al,vec3(0.05),sh); e=mix(e,mix(vec3(1.0,0.86,0.66),c,0.35)*(0.25+1.5*g_night)*(0.5+0.6*texture(g_noise,vec2(u,v)*0.35+k).r),sh); float sg=box(vec2(fract(u/5.5),v/4.2),vec2(0.04,0.76),vec2(0.96,0.97)); e=mix(e,c*c*(0.4+2.6*g_night),sg); ro=mix(ro,0.2,sh); }
			float col=floor(u/1.6); float k=h21(vec2(col,sd*41.0+dir)); float hh=8.0+k*min(sc.y*0.5,26.0); 
			if(k>0.80&&v>5.2&&v<hh&&W>9.0){ float q=fract(u/1.6); float m=box(vec2(q,0.5),vec2(0.12,0.0),vec2(0.88,1.0)); vec3 c=0.5+0.5*cos(6.283*(fract(k*17.0)+vec3(0.0,0.33,0.67))); c=mix(c,vec3(1.0,0.12,0.25),step(0.6,fract(k*29.0))); float rw=(hh-v)/1.6-0.25; float wd=floor(fract(k*53.0)*16.0); float gph=rw>0.0?textureLod(signs,vec2((wd+clamp((q-0.12)/0.76,0.02,0.98))/16.0,fract(rw/8.0)),clamp(log2(max(fwidth(v)/1.6*64.0,0.01)),0.0,5.0)).r:0.0; float inv=step(0.70,fract(k*71.0)); gph=mix(gph,1.0-gph,inv); float fr=1.0-box(vec2(q,(hh-v)/max(hh-5.2,1.0)),vec2(0.17,0.012),vec2(0.83,0.988)); gph=max(gph,fr); al=mix(al,vec3(0.02),m); e=mix(e,mix(c*0.03,mix(c,vec3(1.0),0.35),gph)*mix(0.45,3.4,g_night)*mix(1.0,0.28,inv)*mix(1.0,0.35+0.65*step(0.03,fract(g_time*0.31*k+k)),step(0.95,k)),m); }
			if(s3>0.90&&sc.y>34.0&&v>sc.y*0.55&&v<sc.y*0.55+W*0.56){ vec2 q=vec2(u/W,(v-sc.y*0.55)/(W*0.56)); float m=box(q,vec2(0.05),vec2(0.95)); float t=g_time*0.12+sd*10.0; vec2 z=q*3.0; float a1=texture(g_noise,z*0.11+vec2(t*0.4,floor(t)*0.37)).r; vec3 c=0.5+0.5*cos(6.283*(a1*2.2+t*0.25+vec3(0.0,0.33,0.67))); c*=0.55+0.9*smoothstep(0.42,0.5,abs(fract(a1*5.0)-0.5)); e=mix(e,c*mix(0.8,2.6,g_night),m); al=mix(al,vec3(0.01),m); }
		}
	} else {
		float n=max(1.0,floor(W/2.6)); float cx=u/W*n; float cy=v/3.0; vec2 id=floor(vec2(cx,cy)); vec2 f=fract(vec2(cx,cy)); float h=h21(id+sd*57.0+dir); vec3 pc=style<2.5?mix(mix(vec3(0.93,0.80,0.60),vec3(0.90,0.62,0.48),step(0.4,s1)),vec3(0.95,0.91,0.82),step(0.7,s1)):mix(vec3(0.30,0.20,0.13),vec3(0.42,0.12,0.09),step(0.65,s1)); al=wall*pc*(style<2.5?1.15:1.5);
		float w=box(f,vec2(0.34,0.26),vec2(0.66,0.78)); float sh=box(f,vec2(0.17,0.24),vec2(0.83,0.80))-w; float fr=box(f,vec2(0.31,0.23),vec2(0.69,0.81))-w; vec3 sc2=mix(vec3(0.12,0.26,0.22),vec3(0.15,0.24,0.38),step(0.5,s2)); al=mix(al,style<2.5?sc2*(0.7+0.3*step(0.3,fract(v*14.0))):vec3(0.7),clamp(style<2.5?sh:fr,0.0,1.0)); al=mix(al,vec3(0.03,0.04,0.05),w); ro=mix(0.88,0.08,w); e=vec3(1.0,0.66,0.34)*w*step(0.42,h)*g_night*1.4; al*=0.72+0.28*smoothstep(0.0,1.4,v);
	}
	al*=mix(1.0,0.7,g_wet*0.7); ALBEDO=al; ROUGHNESS=mix(ro,ro*0.6,g_wet); METALLIC=me; EMISSION=e; SPECULAR=0.5;
}
