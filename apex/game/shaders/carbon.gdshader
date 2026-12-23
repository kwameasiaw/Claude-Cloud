shader_type spatial;
varying vec3 op; varying vec3 on;
void vertex(){ op=VERTEX; on=NORMAL; }
void fragment(){
	vec3 a=abs(on); vec2 p=(a.y>a.x&&a.y>a.z?op.xz:(a.x>a.z?op.zy:op.xy))*170.0; vec2 c=floor(p); float tw=mod(c.x+c.y,4.0); float w=step(tw,1.5); vec2 f=fract(p); float s=w>0.5?sin(f.x*3.14):sin(f.y*3.14); float d=smoothstep(4.6,1.6,-VERTEX.z);
	ALBEDO=vec3(mix(0.022,mix(0.010,0.050,w)*(0.6+0.6*s),d)); METALLIC=0.25; ROUGHNESS=mix(0.38,0.30+0.18*w,d); SPECULAR=0.32; CLEARCOAT=0.30; CLEARCOAT_ROUGHNESS=0.12;
}
