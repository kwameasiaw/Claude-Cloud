shader_type spatial;
render_mode cull_back,shadows_disabled,specular_disabled;
uniform vec3 low:source_color=vec3(0.2,0.25,0.12); uniform vec3 high:source_color=vec3(0.9); uniform vec3 rock:source_color=vec3(0.3,0.28,0.26); uniform float snowline=400.0; uniform float sea=-1000.0;
uniform sampler2D noise2:repeat_enable,filter_linear_mipmap; uniform sampler2D r_n:repeat_enable,filter_linear_mipmap;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp=VERTEX; wn=NORMAL; }
void fragment(){
	vec3 N=normalize(wn); float n=texture(noise2,wp.xz*0.0011).r,m=texture(noise2,wp.xz*0.0063).r; vec4 rr=texture(r_n,wp.xz*0.0021)+texture(r_n,wp.zy*0.0021); vec2 q=(rr.xy-1.0)*1.1; N=normalize(N+vec3(q.x,0.0,-q.y)*0.6);
	float s=smoothstep(snowline-60.0,snowline+90.0,wp.y+260.0*(n-0.5)+90.0*(m-0.5)); s*=smoothstep(0.50,0.72,N.y+0.25*(m-0.5)); float r=smoothstep(0.86,0.70,wn.y+0.15*(n-0.5));
	vec3 c=mix(low*(0.6+0.8*n),rock*(0.6+0.8*m),r); c=mix(c,high,s); ALBEDO=c; ROUGHNESS=0.95; NORMAL=normalize((VIEW_MATRIX*vec4(N,0.0)).xyz);
}
