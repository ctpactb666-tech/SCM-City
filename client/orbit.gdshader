shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never;
uniform sampler2D day_tex:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D night_tex:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D vapour:filter_linear_mipmap,repeat_enable;
uniform float angle;
uniform float horizon;
uniform float transit;
uniform float heat;
float star(vec2 v){
 vec3 p=fract(vec3(v.xyx)*.1031);
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
void vertex(){ POSITION=vec4(VERTEX.xy,CLIP_SPACE_FAR,1.); }
void fragment(){
 vec2 screen=(SCREEN_UV-.5)*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.);
 screen/=min(1.,VIEWPORT_SIZE.x/VIEWPORT_SIZE.y);
 vec2 p=mix(screen/.402,(screen-vec2(0.,2.34))/2.47,horizon);
 float r=length(p);
 vec3 sun=normalize(vec3(-.84,.46,.32));
 float sd=length(screen+vec2(.5,.238));
 vec2 cell=screen*340.;
 vec3 c=vec3(.002,.005,.023)+vec3(.73,.85,1.)*pow(star(floor(cell)),86.)*(1.-smoothstep(.05,.46,length(fract(cell)-.5)));
 c+=vec3(1.,.79,.52)*(.00083/(sd*sd+.00048)+.043*exp(-abs(screen.y+.238)*200.)+1.-smoothstep(.023,.026,sd));
 c+=vec3(.12,.43,1.)*exp(-abs(r-1.)*47.);
 if(r<1.){
  vec3 n=vec3(p.x,-p.y,sqrt(max(0.,1.-r*r)));
  vec2 uv=vec2(.5+(atan(n.x,n.z)-angle)/TAU,.5-asin(n.y)/PI);
  float f=dot(n,sun);
  vec3 day=texture(day_tex,uv).rgb;
  float cloud=texture(vapour,uv+vec2(.006*sin(angle),0.)).a;
  vec3 noon=mix(day*1.24,vec3(1.),cloud*.87)*(.57+.57*f);
  vec3 dark=texture(night_tex,uv).rgb+vec3(.004,.012,.035)*cloud;
  c=mix(dark,noon,smoothstep(-.19,.18,f))+vec3(.14,.46,.92)*pow(r,12.)*(.46+.64*smoothstep(-.6,.24,f));
  c+=vec3(.8,.41,.13)*exp(-abs(f)*24.)*.11;
 }
 vec2 axis=screen-vec2(0.,-.08);
 float streak=star(vec2(floor(atan(axis.y,axis.x)*230.),floor(length(axis)*9.+transit*6.)));
 c=mix(c,vec3(.012,.024,.059)+smoothstep(.95,1.,streak)*length(axis)*vec3(.55,.74,1.),transit);
 ALBEDO=c+heat*vec3(1.,.34,.04)*(.34+3.*length(screen));
}
