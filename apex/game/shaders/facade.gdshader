shader_type spatial;
render_mode cull_back;
#include "res://shaders/common.gdshaderinc"
// unit box instances; INSTANCE_CUSTOM.x = seed. style: 0 Tokyo mix, 1 desert glass, 2 villa plaster, 3 wood
uniform float style=0.0; uniform sampler2D wall_a:source_color,repeat_enable,filter_linear_mipmap; uniform sampler2D signs:repeat_disable,filter_linear_mipmap_anisotropic; uniform sampler2D wall_n:hint_normal,repeat_enable,filter_linear_mipmap;
varying vec3 lp; varying flat vec3 sc; varying flat float sd; varying flat vec3 ln; varying flat vec3 ev; varying float cr; varying flat float tier; varying flat float by;
void vertex(){ ev=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz; sc=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz)); sd=INSTANCE_CUSTOM.x; tier=INSTANCE_CUSTOM.y; by=INSTANCE_CUSTOM.w; cr=COLOR.r;
	VERTEX.xz+=(UV*INSTANCE_CUSTOM.z-sign(VERTEX.xz)*UV2.x)/sc.xz; VERTEX.y+=UV2.y/sc.y; lp=(VERTEX+vec3(0.5,0.0,0.5))*sc; ln=NORMAL; }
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
	vec3 vl=lp-(ev+vec3(0.5,0.0,0.5))*sc;
	if(cr>1.5&&cr<2.5){ al=wall*0.62; ro=0.8; }
	else if(ln.y>0.5){ al=wall*0.45; ro=0.9; if(style<0.5||style>0.5&&style<1.5){ al*=0.75+0.5*texture(g_noise,lp.xz*0.06+sd).r; if(sc.y>70.0&&style<0.5){ float b=smoothstep(0.7,0.2,min(length(lp.xz-vec2(0.8)),length(lp.xz-sc.xz+vec2(0.8)))); e=vec3(9.0,0.2,0.1)*b*g_night*(0.5+0.5*sin(g_time*2.0+sd*20.0)); } } }
	else if(style<1.5&&cr>0.5){ // rounded corner: wraps the glass on curtain walls, a plain pier on masonry
		float glass=style>0.5?1.0:step(0.52,s1); float fh=glass>0.5?3.6:3.1; float fy=v/fh; float lod=clamp(fwidth(fy)*1.2-0.35,0.0,1.0); float ang=atan(ln.z,ln.x)*4.5; float g=glass*mix(smoothstep(0.05,0.07,fract(fy))*smoothstep(0.90,0.88,fract(fy)),0.84,lod);
		vec3 base=style>0.5?mix(vec3(0.62,0.56,0.46),vec3(0.42,0.46,0.50),s2):mix(mix(vec3(0.36),vec3(0.52,0.46,0.40),s2),vec3(0.20,0.21,0.23),step(0.7,s3)); al=mix(wall*base*1.9,mix(vec3(0.03,0.05,0.07),vec3(0.05,0.10,0.13),s3),g); ro=mix(0.75,0.06,g); me=0.55*g; float h=h21(vec2(floor(fy),sd*97.0+floor(ang))); e=mix(vec3(1.0,0.72,0.42),vec3(0.75,0.88,1.0),step(0.55,fract(h*13.0+s1)))*step(0.72,h)*g*g_night*0.35*fract(h*37.0); if(tier<0.5&&v<4.2&&style<0.5){ al=wall*0.5; e=vec3(0.0); } }
	else if(style<1.5){
		float glass=style>0.5?1.0:step(0.52,s1); float fh=glass>0.5?3.6:3.1; float bw=glass>0.5?1.7:mix(2.2,3.6,s2); float n=max(1.0,floor(W/bw)); float cx=u/W*n; float cy=v/fh; vec2 id=floor(vec2(cx,cy)); vec2 f=fract(vec2(cx,cy)); float h=h21(id+vec2(sd*97.0+dir*13.0,sd*31.0)); float hf=h21(vec2(id.y,sd*53.0));
		vec2 a=glass>0.5?vec2(0.03,0.05):vec2(0.16,0.28),b=glass>0.5?vec2(0.97,0.90):vec2(0.84,0.86); float lod=clamp(max(fwidth(cx),fwidth(cy))*1.2-0.35,0.0,1.0); vec3 vn=normalize(ln); float vu=abs(ln.x)>0.5?vl.z:vl.x; if(ln.x>0.5||ln.z<-0.5) vu=-vu; vec3 vr=vec3(vu,vl.y,max(-dot(vl,vn),0.01));
		// recessed windows: follow the view ray through the reveal to the pane behind
		vec2 cell=vec2(W/n,fh); float dp=(glass>0.5?0.11:0.30)*(1.0-smoothstep(90.0,220.0,dist)); vec2 f2=f+clamp(vr.xy/vr.z*dp,vec2(-3.0),vec2(3.0))/cell; float w0=box(f,a,b); float w=w0*step(a.x,f2.x)*step(f2.x,b.x)*step(a.y,f2.y)*step(f2.y,b.y); float rev=w0-w; if(w0>0.5) f=clamp(f2,a,b); w=mix(w,(b.x-a.x)*(b.y-a.y),lod);
		vec3 base=style>0.5?mix(vec3(0.62,0.56,0.46),vec3(0.42,0.46,0.50),s2):mix(mix(vec3(0.36),vec3(0.52,0.46,0.40),s2),vec3(0.20,0.21,0.23),step(0.7,s3)); al=wall*base*1.9; vec3 gl=mix(vec3(0.03,0.05,0.07),vec3(0.05,0.10,0.13),s3); al*=1.0-rev*(f2.y>b.y?0.72:(f2.y<a.y?0.05:0.48)); al*=1.0-0.16*texture(g_noise,vec2(u*0.22,v*0.018)+sd).r-0.10*smoothstep(0.75,1.0,texture(g_noise,vec2(u,v)*0.03+sd).r); al=mix(al,gl,w); float fm=w*max(smoothstep(0.035,0.025,min(f.x-a.x,b.x-f.x)*cell.x*0.5),glass>0.5?0.0:smoothstep(0.03,0.02,abs(f.x-0.5)*cell.x))*(1.0-lod)*step(dist,120.0); al=mix(al,base*0.5,fm); w*=1.0-fm; ro=mix(0.75,0.06,w); me=mix(0.0,0.55,w)*mix(0.4,1.0,glass);
		float on=step(mix(0.80,0.60,s2)+0.16*step(0.7,hf),h); on=mix(on,0.26,lod); vec3 lc=mix(vec3(1.0,0.72,0.42),vec3(0.75,0.88,1.0),step(0.55,fract(h*13.0+s1)));
		float par=0.55+0.45*smoothstep(0.0,1.0,f.y); vec2 iv=vec2(cx*3.0+sd*70.0,cy*2.0); float fu=mix(texture(g_noise,iv*0.07+h).r,0.5,lod); float blind=step(1.0-0.55*fract(h*19.0),f.y)*step(0.5,fract(h*23.0)); e=lc*on*w*g_night*(0.06+0.95*pow(fract(h*37.0),2.2))*(0.35+1.1*smoothstep(0.35,0.95,f.y))*(0.35+1.3*fu)*mix(1.0,0.35,blind)*(style>0.5?0.8:1.0);
		float nr=(1.0-smoothstep(70.0,130.0,dist))*(1.0-lod);
		if(nr>0.01&&on>0.5&&w>0.01&&g_night>0.02){
			vec3 dv=lp-(ev+vec3(0.5,0.0,0.5))*sc; vec3 nn=normalize(ln); float du=abs(ln.x)>0.5?dv.z:dv.x; if(ln.x>0.5||ln.z<-0.5) du=-du; vec3 rm=room(f*vec2(W/n,fh),vec2(W/n,fh),normalize(vec3(du,dv.y,-dot(dv,nn))),h,lc);
			float mu=smoothstep(0.022,0.012,abs(fract(f.x*2.0+0.5)-0.5)*0.5)+smoothstep(0.020,0.010,abs(f.y-0.66)); vec3 ei=rm*w*g_night*(0.16+0.55*fract(h*37.0))*mix(1.0,0.30,blind)*(1.0-0.92*clamp(mu,0.0,1.0)); e=mix(e,ei,nr);
		}
		if(style<0.5&&by<1.0){ // street level shops and neon signage
			if(v<4.2){ float bn=max(1.0,floor(W/5.5)); float sx=u/W*bn; float bay=W/bn; vec2 q=vec2(fract(sx)*bay,v); float k=h21(vec2(floor(sx),sd*77.0+dir)); float k2=fract(k*37.0); vec3 c=0.5+0.5*cos(6.283*(k+vec3(0.0,0.33,0.67))); c=mix(c,vec3(0.85,0.10,0.10),step(0.70,k2));
				vec2 fb=vec2(bay-0.22,2.92); float sh=box(q,vec2(0.22,0.18),fb); vec3 lc=mix(vec3(1.0,0.80,0.55),vec3(0.90,0.96,1.0),step(0.5,fract(k*7.0))); vec3 rm=room(clamp(q,vec2(0.22,0.0),fb)-vec2(0.22,0.0),fb-vec2(0.22,0.0),normalize(vr),k,lc);
				float shelf=step(0.5,h21(floor(vec2(q.x*4.0,q.y*2.6))+k*9.0))*step(q.y,1.9); vec3 goods=0.35+0.55*cos(6.283*(h21(floor(vec2(q.x*4.0,q.y*2.6))+k)+vec3(0.0,0.33,0.67))); float nl=1.0-smoothstep(0.02,0.10,fwidth(q.x)); rm=mix(rm,rm*(0.35+goods),shelf*0.65*nl);
				float mx=abs(fract(q.x/bay*3.0+0.5)-0.5)*bay/3.0; float mull=max(smoothstep(0.05,0.035,mx),smoothstep(0.035,0.02,abs(q.y-2.35)))*sh; float shut=step(0.86,fract(k*91.0)); vec3 wl=wall*mix(vec3(0.30),c,0.18);
				al=mix(wl,vec3(0.02,0.025,0.03),sh); e=rm*sh*(1.0-mull)*(1.0-shut)*(0.10+0.85*g_night); al=mix(al,vec3(0.06),mull); al=mix(al,vec3(0.42,0.44,0.45)*(0.7+0.3*step(0.5,fract(q.y/0.11))),shut*sh); ro=mix(0.7,0.08,sh*(1.0-mull)*(1.0-shut)); me=0.0;
				float sg=box(q,vec2(0.10,3.06),vec2(bay-0.10,3.96)); if(sg>0.0){ float wd=floor(fract(k*53.0)*16.0); float tx=(q.x-bay*0.5)/0.72+2.5; float gph=tx>0.0&&tx<5.0?textureLod(signs,vec2((wd+0.04+0.92*fract(tx))/16.0,(floor(tx)+clamp((3.87-q.y)/0.72,0.0,0.999))/8.0),clamp(log2(max(fwidth(v)/0.72*64.0,0.01)),0.0,4.0)).r:0.0; float inv=step(0.45,k2); vec3 bg=mix(c*0.10,mix(c,vec3(1.0),0.12)*0.75,inv); vec3 fg=mix(mix(c,vec3(1.0),0.5),vec3(0.02),step(0.75,fract(k*17.0))*inv); if(inv>0.5&&fract(k*17.0)<0.75) fg=vec3(1.0); vec3 sc3=mix(bg,fg,gph); al=mix(al,sc3*0.8,sg); ro=mix(ro,0.35,sg); e=mix(e,sc3*(0.05+mix(1.9,0.75,inv)*g_night),sg); } }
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
