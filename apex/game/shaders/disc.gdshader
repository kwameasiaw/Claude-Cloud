shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
uniform float heat=0.0; uniform float spin=0.0;
varying vec3 op; varying vec3 on;
void vertex(){ op=VERTEX; on=NORMAL; }
void fragment(){
	float r=length(op.yz); float an=atan(op.y,op.z); float face=smoothstep(0.7,0.9,abs(on.x)); float d=smoothstep(6.0,1.5,-VERTEX.z)*face; vec2 q=vec2(an*36.0/6.2831853+r*22.0,(r-0.095)/0.024); vec2 f=fract(q)-0.5; float hole=smoothstep(0.24,0.18,length(f*vec2(r*4.0,1.0)))*step(0.0,q.y)*(1.0-smoothstep(0.1,0.6,spin))*d;
	vec3 al=vec3(0.23,0.23,0.24)*(0.9+0.2*sin(r*2600.0)*d); ALBEDO=mix(al,vec3(0.01),hole); METALLIC=0.75*(1.0-hole); ROUGHNESS=0.38; EMISSION=vec3(3.2,0.55,0.05)*heat*heat*face*smoothstep(0.09,0.15,r);
}
