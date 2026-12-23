shader_type spatial;
varying vec3 op; varying vec3 on;
void vertex(){ op=VERTEX; on=NORMAL; }
float hexd(vec2 p){ p=abs(p); return max(dot(p,vec2(0.5,0.8660254)),p.x); }
void fragment(){ vec3 a=abs(on); vec2 p=(a.y>a.x&&a.y>a.z?op.xz:(a.x>a.z?op.zy:op.xy))*48.0; vec2 r=vec2(1.0,1.7320508),h=r*0.5; vec2 x=mod(p,r)-h,y=mod(p-h,r)-h; vec2 g=dot(x,x)<dot(y,y)?x:y; float e=smoothstep(0.38,0.45,hexd(g)); float d=smoothstep(18.0,5.0,-VERTEX.z); e=mix(0.35,e,d);
	ALBEDO=vec3(0.006)+vec3(0.035)*e; ROUGHNESS=mix(0.9,0.35,e); METALLIC=0.5*e; }
