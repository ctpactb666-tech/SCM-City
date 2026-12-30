shader_type spatial;
render_mode cull_disabled;
uniform bool shore=false;
varying vec3 p;
float hash(vec2 v){
 vec3 x=fract(v.xyx*vec3(.1031,.103,.0973));
 x+=dot(x,x.yzx+33.33);
 return fract((x.x+x.y)*x.z);
}
void vertex(){
 vec2 v=VERTEX.xz;
 if(!shore) VERTEX.y+=.155*sin(.39*v.x+.21*v.y)+.128*sin(.53*v.y+.18*sin(v.x))+.057*cos(.91*v.x-.62*v.y);
 p=VERTEX;
}
void fragment(){
 vec2 q=p.xz;
 float range_m=length(VERTEX);
 float wave=q.x*9.5+q.y*2.+1.8*sin(q.y*1.85+cos(q.x))+sin(.7*q.x-.62*q.y);
 float ridge=.64*sin(wave)+.21*cos(2.*wave);
 float sand=hash(floor(q*207.))-.5;
 float detail=1.-smoothstep(3.,16.,range_m);
 float bed=.5+.24*sin(.67*q.x+sin(1.37*q.y))+.23*cos(.95*q.y+.51*q.x);
 vec3 ground=mix(vec3(.32,.33,.22),vec3(.89,.8,.57),bed)*(.91+.14*ridge*detail+.26*sand*detail);
 vec2 u=q*2.8;
 float t=TIME*.64;
 u+=.68*sin(u.yx*1.4+t)+.43*sin(u*.94-t+cos(u.yx));
 float d=abs(sin(u.x+t)+cos(1.13*u.y-t)+.37*cos(u.x+u.y+.48*t));
 float caustic=(.26*exp(-4.*d)+.64*exp(-17.*d))*(.71+.28*sin(q.y+q.x+t));
 float dry=shore?smoothstep(-1.7,-.38,p.y):.0;
 ALBEDO=mix(ground*vec3(.68,.82,.83),COLOR.rgb,dry);
 EMISSION=ground*vec3(.26,.39,.39)*(.45+caustic)*(1.-dry);
 ROUGHNESS=.94;
}
