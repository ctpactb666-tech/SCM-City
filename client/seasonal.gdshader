shader_type spatial;
render_mode cull_disabled;
uniform int season;
uniform float damp;
uniform float darkness;
uniform vec4 road_car;
float hashroad(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));
 q+=dot(q,q.yzx+19.19);
 return fract((q.x+q.y)*q.z);
}
float patch_noise(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hashroad(i),hashroad(i+vec2(1.,0.)),f.x),mix(hashroad(i+vec2(0.,1.)),hashroad(i+1.),f.x),f.y);
}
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
 ROUGHNESS=.84;
 bool coast_road=world.x< -480. && world.z> -13.6 && world.z<16.;
 bool paved=up>.94 && ((world.y>=-.11 && world.y<.035) || coast_road) && c.b>c.r && c.r<.52;
 if(paved){
  vec2 uv=world.xz;
  vec3 ray=CAMERA_POSITION_WORLD-world;
  float near_field=1.-smoothstep(28.,100.,length(ray));
  ray=normalize(ray);
  float breakup=patch_noise(uv*vec2(.31,.23));
  float detail=patch_noise(uv*vec2(2.4,1.7));
  float grit=hashroad(floor(uv*71.))*near_field;
  float wet=damp*(.31+.69*smoothstep(.35,.68,breakup+.21*detail));
  float wet_rim=pow(1.-clamp(ray.y,0.,1.),3.)*wet;
  float edge=min(abs(mod(uv.x+48.,96.)-48.),abs(mod(uv.y+48.,96.)-48.));
  if(coast_road)edge=0.;
  float tracks=(1.-smoothstep(.0,.37,abs(abs(edge-3.1)-.79)))*.1;
  ALBEDO=c*(.83+.14*grit+.08*detail-.43*wet-tracks);
  if(season==0)ALBEDO=mix(ALBEDO,vec3(.77,.84,.91),.73*smoothstep(6.6,8.7,edge+breakup*.66));
  ROUGHNESS=clamp(.78-.66*wet+.08*detail,.1,.84);
  SPECULAR=.26+.55*wet;
  vec3 gleam=mix(vec3(.39,.51,.6),vec3(.064,.12,.17),darkness)*wet_rim;
  if(road_car.w>0.){
   vec2 dir=vec2(sin(road_car.z),-cos(road_car.z));
   vec2 delta=uv-road_car.xy;
   float x=abs(dot(delta,vec2(-dir.y,dir.x)));
   float z=dot(delta,dir);
   float trail=exp(-abs(x-.69)*3.4)*smoothstep(1.47,2.,-z)*(1.-smoothstep(2.,7.,-z));
   gleam+=vec3(.9,.052,.022)*wet*trail*road_car.w*(.57+.56*detail);
   float lights=smoothstep(1.8,4.,z)*(1.-smoothstep(4.,24.,z))*(1.-smoothstep(.1,1.12,abs(x-.72)/max(.4,.13*z)));
   gleam+=vec3(.65,.79,.96)*darkness*lights*(.06+.35*wet)*(.78+.46*breakup);
  }
  EMISSION=gleam;
 }
}
