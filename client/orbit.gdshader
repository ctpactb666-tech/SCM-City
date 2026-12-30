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
 POSITION=vec4(VERTEX.xy,CLIP_SPACE_FAR,1.);
 world_dir=mat3(INV_VIEW_MATRIX)*(INV_PROJECTION_MATRIX*vec4(VERTEX.xy,0.,1.)).xyz;
}
void fragment(){
 vec2 screen=(SCREEN_UV-.5)*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.);
 screen/=min(1.,VIEWPORT_SIZE.x/VIEWPORT_SIZE.y);
 bool chart=horizon<.1;
 vec3 ray=normalize(world_dir);
 vec3 pole=normalize(vec3(.32,-.32,-1.));
 vec3 east=normalize(cross(pole,vec3(0,1,0)));
 vec3 north=cross(east,pole);
 vec2 p=chart?screen/.402:vec2(dot(ray,east),-dot(ray,north))/.543;
 float r=length(p);
 if(!chart && dot(ray,pole)<0.) r=3.;
 vec3 sun=normalize(vec3(-.84,.32,.21));
 vec3 source=normalize(vec3(-.71,.19,-1.));
 float sd=chart?length(screen+vec2(.416,.338)):length(ray-source);
 vec2 space=chart?screen:vec2(atan(ray.x,-ray.z),asin(clamp(ray.y,-1.,1.)));
 vec2 cell=space*297.;
 float luminous=pow(star(floor(cell)),92.);
 vec3 c=vec3(.0013,.003,.012)+vec3(.73,.85,1.)*luminous*(1.-smoothstep(.05,.52,length(fract(cell)-.5)));
 c+=vec3(.014,.019,.036)*noise2(space*4.3)*exp(-abs(space.y-.43*space.x)*4.);
 c+=vec3(1.,.79,.52)*(.00083/(sd*sd+.00048)+.043*exp(-abs(ray.y-source.y)*209.-sd*3.)+1.-smoothstep(.022,.026,sd));
 vec3 luna=normalize(vec3(.98,.26,-1.));
 vec3 me=normalize(cross(luna,vec3(0,1,0)));
 vec2 mp=chart?(screen-vec2(.41,-.347))/.057:vec2(dot(ray,me),-dot(ray,cross(me,luna)))/.071;
 if(length(mp)<1. && (chart||dot(ray,luna)>0.)){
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
   float d=dot(ray,pole)-.543*z;
   vec3 norm=normalize(ray*d-pole);
   n=vec3(dot(norm,east),dot(norm,north),dot(norm,-pole));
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
 float trail=noise2(screen*vec2(6.,16.)+vec2(0.,-phase_time*.28));
 vec3 air=mix(vec3(.055,.175,.42),vec3(.68,.85,.98),smoothstep(-.56,.62,screen.y+trail*.27));
 c=mix(c,air,transit);
 ALBEDO=c+heat*vec3(1.,.34,.04)*(.16+2.6*length(screen));
}
