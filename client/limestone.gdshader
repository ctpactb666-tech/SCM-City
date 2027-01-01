shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
uniform float tide;
float hash(vec2 v){
 vec3 q=fract(vec3(v.xyx)*vec3(.1031,.11369,.13787));
 q+=dot(q,q.yzx+19.19);
 return fract((q.x+q.y)*q.z);
}
float noise2(vec2 uv){
 vec2 i=floor(uv), f=fract(uv);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){p=VERTEX;}
void fragment(){
 vec2 uv=vec2(p.x+p.z*.22,p.z*.7+p.y*1.3);
 float mac=noise2(uv*.37);
 float grain=noise2(uv*5.2);
 float seam=smoothstep(.04,.31,abs(sin(4.3*p.y+.45*p.x+mac*2.7+.3*grain)));
 float wet=1.-smoothstep(-.4,.42,p.y-tide-.07*sin(TIME*1.6+p.x*.39));
 vec3 rock=mix(vec3(.24,.23,.22),vec3(.82,.71,.58),.56*mac+.18*grain+.26*seam);
 vec3 sand=vec3(.95,.83,.66)*(.76+.16*grain+.08*mac);
 vec3 turf=mix(vec3(.19,.34,.21),vec3(.55,.65,.31),mac*.76+grain*.24);
 float beach=smoothstep(45.,48.,p.z)*(1.-smoothstep(.72,.94,abs(COLOR.g-COLOR.r)+p.y*.35));
 if(COLOR.g>COLOR.r)rock=turf;
 if(p.z<42. && COLOR.r>COLOR.g)rock=mix(rock,turf,.69*(1.-smoothstep(15.,26.,p.z+mac*4.)));
 vec3 tint=mix(rock,sand,beach*step(.81,COLOR.r));
 ALBEDO=tint*(1.-.33*wet);
 ROUGHNESS=.89-.62*wet;
 SPECULAR=.15+.32*wet;
}
