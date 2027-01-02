shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never;
uniform sampler2D day_tex:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D night_tex:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D vapour:filter_linear_mipmap,repeat_enable;
uniform float angle;
uniform float horizon;
uniform float transit;
uniform float heat;
uniform float phase_time;
uniform float axis;
uniform float opacity;
uniform bool deep_space;
uniform vec3 earth_dir;
uniform float earth_radius;
uniform vec3 solar;
uniform float sidereal;
uniform float dust;
uniform float overcast;
uniform vec2 path;
varying vec3 world_dir;
float star(vec2 v){
 vec3 p=fract(vec3(v.xyx)*.1031);
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
float noise2(vec2 uv) {
 vec2 p=floor(uv), f=fract(uv);
 f=f*f*(3.-2.*f);
 return mix(mix(star(p),star(p+vec2(1,0)),f.x),mix(star(p+vec2(0,1)),star(p+vec2(1)),f.x),f.y);
}
void vertex(){
 // During transit draw the translucent cloud layer behind the vehicle but
 // in front of distant terrain. Cover the far plane before it changes.
 vec4 layer=PROJECTION_MATRIX*vec4(0.,0.,-174.,1.);
 float depth=transit>.0 ? layer.z/layer.w : CLIP_SPACE_FAR;
 POSITION=vec4(VERTEX.xy,depth,1.);
 world_dir=mat3(INV_VIEW_MATRIX)*(INV_PROJECTION_MATRIX*vec4(VERTEX.xy,0.,1.)).xyz;
}
void fragment(){
 vec2 screen=(SCREEN_UV-.5)*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.);
 screen/=min(1.,VIEWPORT_SIZE.x/VIEWPORT_SIZE.y);
 bool chart=horizon<.1;
 vec3 ray=normalize(world_dir);
 float turn=cos(axis), side=sin(axis);
 ray.xz=mat2(vec2(turn,-side),vec2(side,turn))*ray.xz;
 float arc=smoothstep(.03,1.,1.-transit);
 float radius=mix(.986,.802,arc);
 vec3 pole=normalize(vec3(.04,-mix(4.5,1.58,arc),-1.));
 if(deep_space){pole=earth_dir;radius=earth_radius;}
 vec3 east=normalize(cross(pole,abs(pole.y)>.999 ? vec3(0.,0.,1.) : vec3(0,1,0)));
 vec3 north=cross(east,pole);
 vec2 p=chart?screen/.402:vec2(dot(ray,east),-dot(ray,north))/radius;
 float r=length(p);
 if(!chart && dot(ray,pole)<0.) r=3.;
 vec3 sun=normalize(vec3(-.84,.32,.21));
 vec3 source=normalize(vec3(-.71,.19,-1.));
 if(deep_space){sun=solar;source=sun;}
 float sd=chart?length(screen+vec2(.416,.338)):length(ray-source);
 vec2 space=chart?screen:vec2(atan(ray.x,-ray.z),asin(clamp(ray.y,-1.,1.)));
 if(deep_space){
  vec3 stellar=ray;
  stellar.xz=mat2(vec2(cos(sidereal),sin(sidereal)),vec2(-sin(sidereal),cos(sidereal)))*ray.xz;
  space=vec2(atan(stellar.x,-stellar.z),asin(clamp(stellar.y,-1.,1.)));
 }
 vec2 cell=space*297.;
 float luminous=pow(star(floor(cell)),92.);
 vec3 c=vec3(.0013,.003,.012)+vec3(.73,.85,1.)*luminous*(1.-smoothstep(.05,.52,length(fract(cell)-.5)));
 c+=vec3(.014,.019,.036)*noise2(space*4.3)*exp(-abs(space.y-.43*space.x)*4.);
 c+=vec3(1.,.79,.52)*(.00083/(sd*sd+.00048)+.043*exp(-abs(ray.y-source.y)*209.-sd*3.)+1.-smoothstep(.022,.026,sd));
 if(deep_space){
  vec3 loc=vec3(cos(space.y)*sin(space.x),sin(space.y),-cos(space.y)*cos(space.x));
  vec2 q=vec2(dot(loc,vec3(.65,.66,.367)),dot(loc,vec3(.311,-.71,.632)));
  float band=dot(loc,normalize(vec3(.66,-.24,-.71)));
  float swirl=noise2(q*9.5)*.49+noise2(q*23.9)*.3+noise2(q*81.)*.21;
  float milky=exp(-abs(band+(swirl-.5)*.22)*6.8);
  vec3 tint=mix(vec3(.095,.167,.331),vec3(.46,.29,.167),swirl);
  c+=tint*swirl*milky*(.53+.47*noise2(q*117.));
  float spark=pow(star(floor(space*566.)),26.);
  c+=vec3(.74,.82,1.)*milky*spark*(1.-smoothstep(.08,.51,length(fract(space*566.)-.5)));
  c=mix(c,vec3(.34,.163,.082)+vec3(.5,.32,.195)*exp(-sd*6.),dust*.86);
 }
 vec3 luna=normalize(vec3(.98,.26,-1.));
 vec3 me=normalize(cross(luna,vec3(0,1,0)));
 vec2 mp=chart?(screen-vec2(.41,-.347))/.057:vec2(dot(ray,me),-dot(ray,cross(me,luna)))/.071;
 if(!deep_space && length(mp)<1. && (chart||dot(ray,luna)>0.)){
  float nz=sqrt(max(0.,1.-dot(mp,mp)));
  vec3 mn=vec3(mp.x,-mp.y,nz);
  float regolith=noise2(mp*4.)*.52+noise2(mp*18.)*.2+noise2(mp*63.)*.18;
  c=vec3(.91,.93,.95)*(.064+max(0.,dot(mn,sun)))*(1.26-regolith);
 }
 c+=vec3(.1,.34,.92)*exp(-abs(r-1.)*54.);
 if(r<1.){
  float z=sqrt(max(0.,1.-r*r));
  vec3 n=vec3(p.x,-p.y,z);
  if(!chart){
   float d=dot(ray,pole)-radius*z;
   vec3 norm=normalize(ray*d-pole);
   n=deep_space?norm:vec3(dot(norm,east),dot(norm,north),dot(norm,-pole));
  }
  vec2 uv=vec2(.5+(atan(n.x,n.z)-angle)/TAU,.5-asin(clamp(n.y,-1.,1.))/PI);
  float f=dot(n,sun);
  vec3 day=texture(day_tex,uv).rgb;
  vec2 drift=vec2(phase_time*.00012+.006*sin(angle),.0014*cos(angle));
  float cloud=texture(vapour,uv+drift).a;
  float shadow=texture(vapour,uv+drift+vec2(-.002,-.001)).a;
  float water=smoothstep(.02,.16,day.b-day.r);
  float glint=pow(max(0.,dot(n,normalize(sun+vec3(0.,0.,1.)))),67.)*water;
  vec3 ocean=day*1.36*(1.-shadow*.35)+vec3(.64,.74,.85)*glint;
  vec3 noon=mix(ocean,vec3(1.,.984,.94),cloud*.84)*(.45+.72*f);
  vec3 dark=texture(night_tex,uv).rgb*2.35+vec3(.005,.013,.043)*cloud;
  c=mix(dark,noon,smoothstep(-.16,.19,f));
  c+=vec3(.11,.40,1.)*pow(r,12.)*(.25+.84*smoothstep(-.61,.24,f));
  c+=vec3(.82,.36,.09)*exp(-abs(f)*29.)*(.07+.21*cloud);
 }
 if(!chart && transit>.0001){
  float t=phase_time*.052;
  vec2 q=ray.xz/(abs(ray.y)+.185)+path*3.+vec2(t,.61*t);
  float large=noise2(q*.83);
  float middle=noise2(q*2.35+large+vec2(.73*t,0.));
  float fine=noise2(q*6.7+middle-t);
  float detail=large*.52+middle*.33+fine*.15;
  float billows=smoothstep(.33,.66,detail+.12*overcast);
  vec3 air=mix(vec3(.67,.85,.98),vec3(.039,.162,.40),smoothstep(-.16,.63,ray.y));
  vec3 clouds=mix(vec3(.34,.48,.66),vec3(.97,.989,1.),smoothstep(.26,.71,detail+.09*ray.x));
  air=mix(air,clouds,billows*(1.-smoothstep(.02,.74,ray.y)));
  air+=vec3(.82,.68,.48)*(.014/(sd*sd+.01));
  float veil=overcast*(.36+.44*detail);
  air=mix(air,vec3(.85,.91,.98),veil);
  c=mix(c,air,pow(transit,1.+.62*max(0.,ray.y)));
 }
 ALBEDO=c+heat*vec3(1.,.34,.04)*(.06+1.65*length(screen));
 ALPHA=chart?1.:opacity;
}
