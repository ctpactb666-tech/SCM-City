shader_type spatial;
render_mode cull_disabled;
uniform int season;
uniform float damp;
uniform vec2 showers;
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
// Filter mortar lines in screen space, including oblique angles on mobile.
float seams(vec2 uv,vec2 span){
 vec2 area=max(fwidth(uv),vec2(.0002));
 vec2 margin=abs(fract(uv+.5)-.5);
 vec2 joint=(1.-smoothstep(span,span+area*.85,margin))*(1.-smoothstep(.07,.38,area));
 return max(joint.x,joint.y);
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
 float tag=COLOR.a;
 float range_m=length(CAMERA_POSITION_WORLD-world);
 // The normal defines the uphill direction on pitched roofs and solar racks.
 if(tag>.445 && tag<.5 && up>.52 && up<.999 && range_m<208.){
  vec3 ridge=normalize(vec3(facade.z,0.,-facade.x));
  vec2 slope=vec2(dot(world,ridge),dot(world,cross(facade,ridge)));
  if(tag>.475){
   vec2 grid=slope/vec2(.236,.334);
   grid.x+=mod(floor(grid.y),2.)*.5;
   float lines=seams(grid,vec2(.015,.021));
   float roll=.86+.102*cos(grid.x*6.283)+.14*hashroad(floor(grid));
   vec3 tile=c*roll*(1.-lines*.52)*(1.-damp*.31);
   ALBEDO=mix(tile,ALBEDO,max(cover,smoothstep(82.,208.,range_m)));
   ROUGHNESS=.71-.24*damp;
  }else{
   float frame=seams(slope/vec2(.197,.211),vec2(.009));
   ALBEDO=mix(c+vec3(.11,.148,.15)*frame,ALBEDO,cover);
   ROUGHNESS=.16+.55*cover;
   METALLIC=.28;
   SPECULAR=.65;
  }
 }
 if(tag>.568 && tag<.59 && up>.989){
  float join=seams(world.xz/vec2(1.19,3.55),vec2(.007));
  float stain=texture(field,world.xz*.107).r;
  float roll=.89+.179*stain+.061*hashroad(floor(world.xz/vec2(1.19,3.55)));
  ALBEDO=mix(c*roll*(1.-.43*join-.39*damp),ALBEDO,cover);
  ROUGHNESS=.79-.42*damp;
 }
 if(tag>.60 && tag<.76 && abs(up)<.21 && range_m<160.){
  float u=dot(world,vec3(facade.z,0.,-facade.x));
  vec2 wall=vec2(u,world.y);
  vec2 grid=wall/vec2(1.48,.63);
  bool brick=tag>.65 && tag<.706;
  if(brick)grid=wall/vec2(.46,.19);
  else if(tag>.71)grid=wall/vec2(1.28,2.);
  float row=floor(grid.y);
  if(brick)grid.x+=mod(row,2.)*.5;
  float crack=seams(grid,brick?vec2(.011,.026):vec2(.003,.006));
  float tint=hashroad(floor(grid));
  float grain=texture(field,wall*.082).r;
  float base=.85+.12*tint+.122*grain;
  if(brick)base+=.14*(tint-.6);
  float cornice=smoothstep(.0,.68,mod(world.y+.26,4.));
  vec3 block=c*base*(.76+.24*cornice);
  ALBEDO=mix(c,mix(block,brick?vec3(.69,.626,.55):block*.45,crack*.62),1.-smoothstep(74.,160.,range_m));
 }
 if(tag>.86 && tag<.9 && up>.81){
  float field1=texture(field,world.xz*.011).r;
  float field2=texture(field,world.xz*.14).r;
  float stems=texture(field,world.xz*vec2(1.7,.76)).r;
  vec3 meadow=mix(vec3(.051,.125,.043),vec3(.39,.412,.122),field1*field2*1.63)*(.72+.54*stems);
  if(season==3)meadow=mix(meadow,vec3(.46,.29,.12),field2);
  if(season==0)meadow=mix(meadow,vec3(.774,.831,.903),smoothstep(.19,.62,field1+.4*field2));
  ALBEDO=meadow;
 }
 if(tag>.78 && tag<.83 && up>.92){
  vec2 p=world.xz;
  vec2 k=abs(mod(p+48.,96.)-48.);
  float edge=min(k.x,k.y)-9.;
  vec2 grid=(k.x<k.y?p.yx:p)/vec2(1.24,.82);
  grid.x+=mod(floor(grid.y),2.)*.5;
  float joint=seams(grid,vec2(.006,.009));
  float stain=texture(field,p*.094).r;
  float speck=texture(field,p*.993).r;
  vec3 tile=c*(.74+.11*hashroad(floor(grid))+.16*stain+.09*speck);
  tile*=1.-.33*joint;
  tile*=1.-.28*smoothstep(5.,11.,edge)-.48*damp;
  if(edge<.54){
   tile*=.71+.078*step(.06,fract(edge*7.));
   tile+=vec3(.186,.092,.008)*(1.-smoothstep(.07,.13,abs(edge-.28)))*step(.32,fract(grid.x*5.));
  }
  float snow=(season==0?.80:0.)*smoothstep(.28,.99,stain+.34*smoothstep(.2,4.,edge));
  ALBEDO=mix(tile,vec3(.839,.883,.946)*(.82+.22*speck),snow);
  ROUGHNESS=.86-.45*damp;
 }
 if(tag>.27 && tag<.31 && abs(up)<.2){
  // Separate layers in the lobby slide past the glazing as the camera moves.
  vec3 view_dir=normalize(CAMERA_POSITION_WORLD-world);
  vec3 tangent=vec3(facade.z,0.,-facade.x);
  float u=dot(world,tangent);
  vec2 projected=vec2(dot(tangent,view_dir),view_dir.y)/max(.26,abs(dot(view_dir,facade)));
  vec2 back=vec2(u,world.y)-projected*1.56;
  float entry=hashroad(floor(vec2(u*.18,dot(world,facade))));
  float fins=step(.51,fract(back.x*3.2))*step(.6,fract(.22*back.x));
  float cornice=1.-smoothstep(.017,.071,abs(back.y-2.57));
  float frame=1.-smoothstep(.009,.029,abs(fract(u*.502)-.5));
  float pendants=(1.-smoothstep(.04,.31,length(vec2((fract(back.x*.319)-.5)*3.1,back.y-2.24))))*step(.24,entry);
  float sill=1.-smoothstep(.045,.1,min(abs(world.y-.56),abs(world.y-2.71)));
  vec3 reflection=mix(vec3(.077,.107,.144),vec3(.26,.401,.48),smoothstep(-.31,-.02,-view_dir.y))*(.62+texture(field,vec2(u*.026,world.y*.081)-view_dir.xy*.31).r*.55);
  vec3 timber=mix(vec3(.158,.088,.058),vec3(.33,.216,.121),fins);
  float gloss=pow(1.-clamp(abs(dot(view_dir,facade)),.0,1.),3.);
  vec3 pane=mix(timber,reflection,.42+.43*gloss);
  ALBEDO=mix(pane,c*.67,max(frame,sill));
  EMISSION=(1.-frame)*((1.-darkness)*reflection*.18+vec3(1.,.668,.374)*(.13+.77*darkness)*(.19*entry+.119*fins+.46*cornice+.97*pendants));
  ROUGHNESS=.178;
 }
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
  if(!reduced && wet>.09){
   float dist=length(CAMERA_POSITION_WORLD-world);
   if(dist<22. && showers.x>.08 && season!=0){
    // Expanding rings disappear as the rain eases. Use the simulation clock
    // so puddles freeze on pause and the wet surface dries after a shower.
    vec2 cell=uv*1.72;
    float seed=hashroad(floor(cell));
    vec2 shift=vec2(fract(seed*41.),fract(seed*17.))*.39-.195;
    float rad=length(fract(cell)-.5-shift);
    float phase=fract(showers.y*(1.68+.72*seed)+seed*13.);
    float ring=1.-smoothstep(.007,.037+fwidth(rad),abs(rad-phase*.34));
    gleam+=vec3(.23,.29,.33)*ring*(1.-phase)*wet*wet*(1.-smoothstep(8.,22.,dist))*showers.x;
   }
   if(darkness>.02 && dist<76. && world.z> -576. && world.z<8. && (abs(world.x)<480. || (abs(world.x-1440.)<480. && world.z> -192.))){
    // Reflect the 6.1 m junction lanterns in the local road plane. Resolve
    // the nearest lamp algebraically instead of drawing a second scene.
    vec2 axis=ray.xz/max(length(ray.xz),.001);
    float range_lamp=6.1*length(ray.xz)/max(ray.y,.05);
    vec2 ideal=uv-axis*min(range_lamp,51.);
    vec2 block=mod(ideal+48.,96.)-48.;
    vec2 delta=sign(block)*10.-block+vec2(detail-.5,breakup-.5)*1.32;
    float across=abs(dot(delta,vec2(axis.y,-axis.x)));
    float along=abs(dot(delta,axis));
    float pool=exp(-across*1.39-along*.16)+.34*exp(-across*4.3-along*.088);
    float streak=pool*(1.-smoothstep(32.,63.,range_lamp))*wet*darkness;
    gleam+=vec3(.99,.623,.283)*streak*(.7+detail*1.18)*(.61+grit*.56);
   }
  }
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
