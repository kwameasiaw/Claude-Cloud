shader_type spatial;
render_mode cull_back,shadows_disabled,specular_disabled;
// distant mountains: baked eroded normals + cavity (nmap.xy, .z), scanned rock detail, woods, screes and snow by slope and height
uniform vec3 low:source_color=vec3(0.2,0.25,0.12); uniform vec3 high:source_color=vec3(0.84); uniform vec3 rock:source_color=vec3(0.3,0.28,0.26); uniform float snowline=400.0; uniform float sea=-1000.0; uniform float woods=0.6; uniform float treeline=900.0;
uniform sampler2D noise2:repeat_enable,filter_linear_mipmap; uniform sampler2D r_n:repeat_enable,filter_linear_mipmap; uniform sampler2D r_a:source_color,repeat_enable,filter_linear_mipmap; uniform sampler2D nmap:filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp=VERTEX; wn=NORMAL; }
void fragment(){
	vec3 b=texture(nmap,wp.xz/36864.0+0.5).rgb; vec2 bx=(b.xy-0.5)*2.0; vec3 M=vec3(bx.x,sqrt(max(0.04,1.0-dot(bx,bx))),-bx.y); M.z=bx.y; float dist=-VERTEX.z; float cav=b.z; float n=texture(noise2,wp.xz*0.0011).r,m=texture(noise2,wp.xz*0.0063).r,f=texture(noise2,wp.xz*0.031).r;
	float steep=1.0-M.y; vec3 bw=pow(abs(M),vec3(3.0)); bw/=bw.x+bw.y+bw.z; vec3 q=wp*0.0045; vec3 rk=texture(r_a,q.zy*vec2(1.0,1.6)).rgb*bw.x+texture(r_a,q.xz).rgb*bw.y+texture(r_a,q.xy*vec2(1.0,1.6)).rgb*bw.z; vec4 rr=texture(r_n,q.zy)*bw.x+texture(r_n,q.xz)*bw.y+texture(r_n,q.xy)*bw.z; vec3 N=normalize(M+vec3((rr.x-0.5),0.0,-(rr.y-0.5))*1.3*(0.25+steep*1.6));
	float strata=texture(noise2,vec2(wp.y*0.011+m*0.4,n)).r; float r=smoothstep(0.20,0.36,steep+0.16*(m-0.5)+0.10*(f-0.5)); vec3 rc=rock*(0.55+1.4*dot(rk,vec3(0.33)))*(0.70+0.6*strata); vec3 lc=low*(0.70+0.65*n)*(0.8+0.4*f);
	float tr=woods*smoothstep(0.42,0.60,n*0.6+m*0.4+0.10*(0.5-cav))*(1.0-smoothstep(treeline-120.0,treeline+80.0,wp.y+200.0*(m-0.5)))*(1.0-smoothstep(0.34,0.46,steep)); float spk=texture(noise2,wp.xz*0.11).r; lc=mix(lc,low*vec3(0.42,0.50,0.40)*(0.45+1.1*spk),tr); r*=1.0-tr*0.8;
	vec3 c=mix(lc,rc,r); float s=smoothstep(snowline-60.0,snowline+110.0,wp.y+300.0*(n-0.5)+130.0*(m-0.5)+220.0*(0.5-cav)); s*=1.0-smoothstep(0.30,0.46,steep+0.22*(f-0.5)+0.12*(cav-0.5)); c=mix(c,high,s); c*=mix(0.50,1.18,smoothstep(0.15,0.80,cav));
	ALBEDO=c; ROUGHNESS=0.95; NORMAL=normalize((VIEW_MATRIX*vec4(N,0.0)).xyz); AO=mix(0.55,1.0,smoothstep(0.1,0.6,cav)); AO_LIGHT_AFFECT=0.25;
}
