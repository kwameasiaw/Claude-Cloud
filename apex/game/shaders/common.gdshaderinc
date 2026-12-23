global uniform float g_wet;      // 0..1 surface wetness
global uniform float g_puddle;   // 0..1 standing water
global uniform float g_rain;     // 0..1 falling rain
global uniform float g_night;    // 0..1
global uniform float g_time;
global uniform float g_wind;
global uniform sampler2D g_noise : repeat_enable, filter_linear_mipmap;
float h21(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
vec2 h22(vec2 p){ float n=h21(p); return vec2(n,h21(p+n+17.1)); }
// expanding rain rings, returns xz normal offset
vec2 ripples(vec2 p){
	vec2 r=vec2(0.0);
	for(int l=0;l<2;l++){
		vec2 q=p*(l==0?5.0:7.7)+float(l)*3.7; vec2 c=floor(q), f=fract(q);
		vec2 o=h22(c)*0.6+0.2; float t=fract(g_time*(0.9+0.4*o.x)+o.y*7.0);
		vec2 d=f-o; float dist=length(d); float w=sin((dist-t*0.45)*48.0)*smoothstep(0.09,0.0,abs(dist-t*0.45))*(1.0-t);
		r+=d/max(dist,0.001)*w;
	}
	return r*g_rain;
}
