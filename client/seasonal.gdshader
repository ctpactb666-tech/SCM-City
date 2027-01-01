shader_type spatial;
render_mode cull_disabled;
uniform int season;
varying float up;
varying vec3 world;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 up=(MODEL_NORMAL_MATRIX*NORMAL).y;
}
void fragment(){
 vec3 c=COLOR.rgb;
 float variation=.5+.3*sin(world.x*.67+world.z*.32)+.2*cos(world.z*1.45-world.x);
 if(c.g>c.r*1.14 && c.g>c.b*1.15){
  if(season==3)c=mix(vec3(.57,.14,.045),vec3(.95,.62,.15),variation);
  if(season==1)c*=vec3(1.13,1.21,.97);
 }
 float cover=0.;
 if(season==0){
  cover=smoothstep(.32,.92,up)*smoothstep(.04,.1,world.y);
  if(world.z < -766. && world.x>1030. && up>.85){
   float lane=min(abs(world.x-1248.),abs(world.z+976.));
   if(lane<10. && world.z>=-986.) cover=.04+.37*smoothstep(6.,9.,lane);
  }
  // Ploughed elevated lanes keep the same contrast as the sea-level road.
  // The hillside underneath uses its own rock and snow shader.
  bool bypass=(world.x< -480. || world.x>1920.) && world.z< -23. && world.z> -754.;
  if(bypass && up>.995)cover=.065+.05*variation;
  if(world.y<.01 && up>.9 && world.y>-.11){
   float edge=abs(mod(world.z+48.,96.)-48.);
   float lane=min(edge,abs(mod(world.x+48.,96.)-48.));
   bool winding=world.z< -576. || (world.x>=960. && world.z< -192.) || world.x< -480. || world.x>1920.;
   cover=winding ? (c.g>c.r*1.14 && c.g>c.b*1.15 ? .57 : .06)+.06*variation : .09+.36*smoothstep(5.,8.,lane)+.09*variation;
  }
 }
 ALBEDO=mix(c,vec3(.84,.9,.98)*(.88+.12*variation),cover);
 ROUGHNESS=(season==0 && world.y<.02)?.26:.83;
}
