shader_type spatial;
render_mode cull_disabled;
uniform int season;
uniform float damp;
uniform bool reduced=false;
uniform float darkness;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
varying vec3 facade;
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
 facade=MODEL_NORMAL_MATRIX*NORMAL;
 up=facade.y;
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
 bool window=COLOR.a>.33 && COLOR.a<.42;
 bool distant=COLOR.a>.51 && COLOR.a<.56;
 // Perspective shift through glass. Every apartment independently picks a shade,
 // lighting time and tint from its position; no screen texture or dynamic lights.
 if((window || distant) && abs(up)<.21){
  vec3 axis=normalize(vec3(facade.z,0.,-facade.x));
  vec3 ray=normalize(CAMERA_POSITION_WORLD-world);
  float x=dot(world,axis);
  float z=dot(world,facade);
  vec2 pane=vec2(x/1.82,(world.y+.07)*.25);
  vec2 id=floor(pane);
  float seed=hashroad(id+floor(z*1.3));
  vec2 f=fract(pane);
  float skyward=clamp(.24-ray.y*.9,0.,1.);
  float bevel=smoothstep(.0,.046,min(f.x,1.-f.x));
  float filt=1.-smoothstep(.15,.55,fwidth(pane.x));
  vec2 inside=f+vec2(dot(ray,axis),ray.y)*.245;
  float blind=step(.49,seed)*(1.-smoothstep(.05,.085,1.-inside.y-seed*.48));
  float curtain=1.-smoothstep(.04,.152,abs(inside.x-.86));
  float bounce=reduced?.52:texture(field,vec2(x*.011,world.y*.014)-ray.xy*.06).r;
  float skyline=smoothstep(-.25,.04,skyward-.39+bounce*.38);
  vec3 tint=mix(vec3(.095,.167,.206),vec3(.474,.676,.79),skyline);
  vec3 glass=mix(tint,c,.43)*(.83+.27*seed+.23*bounce);
  glass+=.109*blind+.083*curtain;
  float grid=mix(1.,.51+.49*bevel,filt);
  vec3 shine=mix(vec3(.08,.14,.196),vec3(.52,.635,.679),skyward)*(.094+.18*skyward);
  float lit=smoothstep(.05,.27,darkness)*smoothstep(.39,.46,seed);
  vec3 bulb=mix(vec3(.98,.629,.274),vec3(.873,.851,.668),hashroad(id*1.25));
  float interior=(.64+.24*seed+.14*inside.y)*(1.-.6*curtain-.39*blind);
  if(distant){
   grid*=.66+.34*step(.16,f.y);
   glass=mix(vec3(.615,.646,.704),glass,.68);
   lit*=.78*step(.21,f.y);
  }
  ALBEDO=glass*grid;
  EMISSION=grid*(shine*(1.-darkness*.84)+bulb*lit*interior);
  ROUGHNESS=.23;
  SPECULAR=.57;
 }
 bool coast_road=world.x< -480. && world.z> -13.6 && world.z<16.;
 bool paved=up>.94 && ((world.y>=-.11 && world.y<.035) || coast_road) && c.b>c.r && c.r<.52;
 if(paved && !window && !distant){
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

 // World-locked falloff below the actual street-lamp grid, for paving, kerbs
 // and snow alike. Specular streaks on wet asphalt share these centres.
 if(darkness>.02 && up>.81 && world.y<.24 && world.y>-.14){
  bool within=world.z>-576. && world.z<13. && (abs(world.x)<480. || (abs(world.x-1440.)<480. && world.z> -192.));
  if(within){
   vec2 crosswalk=abs(mod(world.xz+48.,96.)-48.)-10.;
   float d2=dot(crosswalk,crosswalk);
   vec2 mainlight=vec2(mod(world.x+474.,48.)-24.,min(abs(world.z),min(abs(world.z+96.),abs(world.z+576.)))-6.5);
   float fall=dot(mainlight,mainlight);
   float pool=1.-smoothstep(1.,103.,d2);
   float overhead=1.-smoothstep(1.,170.,fall);
   vec3 tint=vec3(.96,.612,.296)*pool+vec3(.81,.727,.554)*overhead;
   EMISSION+=darkness*tint*(.08+ALBEDO*.29);
   if(paved && damp>.01){
    float glint=exp(-abs(mainlight.x)*1.61)*(1.-smoothstep(.0,9.,abs(mainlight.y)));
    EMISSION+=darkness*damp*glint*vec3(.99,.713,.421)*.34;
   }
  }
 }
 if(COLOR.a>.155 && COLOR.a<.19) EMISSION+=darkness*vec3(1.,.73,.45)*1.4;
}
