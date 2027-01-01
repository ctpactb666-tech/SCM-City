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
 float detail=.68*noise2(uv*.74)+.32*noise2(uv*3.1);
 float ridge=1.-abs(2.*noise2(uv*.073+detail*.18)-1.);
 float fleck=.7*ridge+.3*detail;
 float strata=.5+.5*sin(world.y*.54+ridge*4.+world.x*.033+world.z*.075+noise2(world.xz*.014)*7.);
 vec3 stone=mix(vec3(.115,.121,.137),vec3(.46,.395,.32),.87*fleck+.13*strata);
 vec3 grass=mix(vec3(.034,.109,.064),vec3(.285,.384,.142),fleck);
 if(season==3)grass=mix(grass,vec3(.46,.212,.077),fleck*.82);
 float slope=smoothstep(.57,.84,up+.14*(ridge-.5));
 float line=season==0?16.:(season==1?236.:320.);
 float ice=smoothstep(line-23.,line+57.,world.y+49.*(fleck-.5))*smoothstep(.24,.81,up+.23*detail);
 ALBEDO=mix(mix(stone,grass,slope),vec3(.81,.878,.946)*(.84+.16*detail),ice);
 NORMAL=normalize(NORMAL+.095*(detail-.5)*vec3(1.,.72,-.93));
 ROUGHNESS=.89-.24*ice;
}
