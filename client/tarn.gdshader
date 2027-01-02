shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
uniform vec3 deep:source_color;
uniform vec2 radius;
float wave(vec2 p,float t){
 return sin(p.x*3.1+t+sin(.62*p.y+t*.62))*.56+sin(p.y*8.2+1.6*t+p.x*3.3)*.14+sin(p.x*19.7-p.y*12.7-t*.9)*.082;
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 uv=world.xz;
 vec2 p=(UV-.5)*2.5;
 float a=atan(p.y,p.x);
 float shore=length(p)/(1.+.098*sin(3.*a+.4)+.065*cos(5.*a)+.023*cos(9.*a));
 if(shore>1.17)discard;
 float t=TIME*1.35;
 float rip=wave(uv,t);
 vec2 slope=vec2(rip-wave(uv+vec2(.041,0.),t),rip-wave(uv+vec2(0.,.041),t));
 vec3 n=normalize(vec3(slope.x*.32,1.,slope.y*.27));
 vec3 eye=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 vec3 ray=reflect(-eye,n);
 float fresnel=.09+.86*pow(1.-clamp(dot(n,eye),0.,1.),3.);
 float ridges=.22+.093*sin(7.*ray.x+3.1*ray.z)+.037*sin(21.*ray.z-11.*ray.x)+rip*.016;
 vec3 refl=mix(vec3(.029,.086,.073),vec3(.39,.62,.86),smoothstep(ridges-.04,ridges+.02,ray.y));
 vec3 water=mix(deep,vec3(.046,.295,.242),smoothstep(.59,.98,shore+.036*rip));
 ALBEDO=mix(water,refl,fresnel);
 NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
 ROUGHNESS=.14;
 SPECULAR=.65;
}
