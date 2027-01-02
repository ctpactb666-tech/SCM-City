shader_type spatial;
render_mode cull_disabled;
uniform int season=2;
varying vec3 world;
varying float up;
void vertex(){
 world=VERTEX;
 up=NORMAL.y;
}
float hash21(vec2 p){
 vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.z)*v.y);
}
float noise2(vec2 uv){
 vec2 a=floor(uv), f=fract(uv);
 f=f*f*(3.-2.*f);
 return mix(mix(hash21(a),hash21(a+vec2(1.,0.)),f.x),mix(hash21(a+vec2(0.,1.)),hash21(a+vec2(1.)),f.x),f.y);
}
void fragment(){
 vec2 uv=world.xz+world.y*vec2(.34,.62);
 float detail=.54*noise2(uv*.74)+.31*noise2(uv*3.1)+.15*noise2(uv*.18);
 float ridge=1.-abs(2.*noise2(uv*.073+detail*.18)-1.);
 float fleck=.7*ridge+.3*detail;
 float strata=noise2(vec2(uv.x*.082,world.y*.31+noise2(uv*.041)*2.8+uv.y*.071));
 float slab=noise2(world.xz*.017+vec2(.31,-.17)*ridge);
 vec3 stone=mix(vec3(.115,.121,.137),vec3(.46,.395,.32),.87*fleck+.13*strata);
 vec3 grass=mix(vec3(.016,.052,.026),vec3(.219,.343,.098),fleck);
 float forest=noise2(world.xz*.031+.21*ridge);
 grass*=.61+.62*forest;
 stone*=.39+.29*strata+.27*forest+.54*slab;
 if(season==3)grass=mix(grass,vec3(.46,.212,.077),fleck*.82);
 float slope=smoothstep(.57,.84,up+.14*(ridge-.5));
 float line=season==0?104.:(season==1?215.:302.);
 line+=38.*(noise2(world.xz*.011)-.5);
 float ice=smoothstep(line-23.,line+57.,world.y+49.*(fleck-.5))*smoothstep(.64,.97,up+.093*detail+.24*(slab-.5));
 ALBEDO=mix(mix(stone,grass,slope),vec3(.81,.878,.946)*(.84+.16*detail),ice);
 NORMAL=normalize(NORMAL+.095*(detail-.5)*vec3(1.,.72,-.93));
 ROUGHNESS=.89-.24*ice;
}
