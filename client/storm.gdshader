shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float time_s;
uniform float fade;
uniform float light;
uniform float night;
uniform int layer;
varying vec3 world;
float n(vec2 p){return texture(grain,p/128.).r;}
float cloud(vec2 p){
 float a=n(p);
 p=mat2(vec2(1.7,1.3),vec2(-1.3,1.7))*p;
 return a*.45+n(p+a*.42)*.29+n(p*2.08)*.17+n(p*4.28)*.09;
}
void vertex(){
 if(layer==1){
  float h=1.-UV.y;
  float a=UV.x*6.2831853;
  float radius=5.+4.8*h+8.*h*h+57.*pow(h,8.);
  float bend=h*(1.-h);
  radius*=1.+.085*sin(a*3.+h*31.+time_s*3.)+.064*cos(a*5.+h*21.-time_s*2.);
  VERTEX.xz=vec2(cos(a),sin(a))*radius+bend*vec2(57.*sin(h*4.+time_s*.35),32.*cos(h*5.+time_s*.51));
 }
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 float t=time_s;
 vec3 tint=vec3(.76,.87,1.);
 if(layer==0){
  vec2 p=world.xz*.012+vec2(.082,-.047)*t;
  float a=cloud(p*.75);
  float b=cloud(p*2.1+a*1.7+vec2(.123,.08)*t);
  float l=smoothstep(.15,.83,a*.57+b*.43);
  float horizon=smoothstep(180.,765.,length(world.xz-CAMERA_POSITION_WORLD.xz));
  ALBEDO=tint*((.042+l*l*.37)*(1.-night*.66)+light*(.26+.52*b));
  ALPHA=fade*(1.-horizon);
 }else if(layer==1){
  float h=1.-UV.y;
  float spin=UV.x*128.+t*13.+h*160.;
  float wisps=cloud(vec2(spin*.25,h*56.-t*1.7));
  float strands=n(vec2(spin,h*115.-t*3.));
  float edge=abs(dot(NORMAL,VIEW));
  float density=clamp(.24+edge*.67+wisps*.47-.18*strands,0.,1.);
  ALBEDO=tint*((.015+wisps*.162+strands*.048+.105*(1.-edge))*(1.-night*.52)+light*.42);
  ALPHA=density*fade*(1.-smoothstep(.88,1.,h))*smoothstep(.0,.064,h);
 }else{
  float h=1.-UV.y;
  float x=abs(UV.x-.5)*2.;
  float a=cloud(vec2(UV.x*12.+t*2.8,h*7.-t*2.2));
  float r=x+.64*h+.4*(a-.5);
  ALBEDO=tint*(.32+.41*a+light*.37)*(1.-night*.65);
  ALPHA=fade*(1.-smoothstep(.28,1.,r))*smoothstep(.08,.51,a)*smoothstep(.0,.17,h)*(1.-smoothstep(.36,1.,h));
 }
}
