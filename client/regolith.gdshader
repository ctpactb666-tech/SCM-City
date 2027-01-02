shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
uniform sampler2D topo:filter_linear,repeat_enable;
uniform float radius;
uniform vec3 vehicle;
uniform float altitude = 1000.;
uniform vec3 astronaut;
uniform bool eva;
uniform bool red_world;
uniform float spin;
vec3 body_dir(vec3 v, float a){
 return vec3(v.x*cos(a)-v.z*sin(a),v.y,v.x*sin(a)+v.z*cos(a));
}
uniform vec3 sunlight;
varying vec3 rock;
varying vec3 dir;

vec2 spherical(vec3 d) {
 return vec2(.5+atan(d.x,d.z)/TAU,clamp(.5-asin(clamp(d.y,-1.,1.))/PI,.000977,.999023));
}
float hash(vec2 p){
 vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.z)*v.y);
}
float noise2(vec2 uv) {
 vec2 p=floor(uv), f=fract(uv);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(p),hash(p+vec2(1,0)),f.x),mix(hash(p+vec2(0,1)),hash(p+vec2(1)),f.x),f.y);
}
void vertex(){
 dir=body_dir(normalize(mat3(MODEL_MATRIX)*VERTEX),spin);
 float height=(textureLod(topo,spherical(dir),0.).r*255.-128.)*.125;
 VERTEX*=radius+height;
 rock=dir*(radius+height);
}
void fragment(){
 vec3 d=normalize(dir);
 vec2 p=spherical(d);
 vec3 data=texture(topo,p).rgb;
 vec2 delta=vec2(1./1024.,0.);
 vec2 dx=vec2(texture(topo,p+delta).r-texture(topo,p-delta).r,
 texture(topo,p+delta.yx*2.).r-texture(topo,p-delta.yx*2.).r);
 vec3 east=normalize(vec3(d.z,0.,-d.x));
 vec3 south=cross(east,d);
 vec3 n=normalize(d-2.37*(dx.x*east+dx.y*south));
 vec2 uv=rock.xz+rock.y*vec2(.63,.91);
 float near_lod=1.-smoothstep(42.,310.,length(VERTEX));
 float grit=.5;
 if(near_lod>.0){
  grit=mix(.5,noise2(uv*.72)*.43+noise2(uv*4.81)*.28+noise2(uv*42.)*.29,near_lod);
 }
 float light=dot(n,body_dir(sunlight,spin));
 float relief=clamp(.94+(data.b-.5)*.51+(grit-.5)*1.05,.27,1.42);
 float value=pow(data.g,1.44)*relief*(.146+1.53*max(light,0.));
 value+=.107*(1.-smoothstep(3.,21.,length(VERTEX)))*relief;
 ALBEDO=mix(vec3(.71,.81,1.03),vec3(1.,.959,.887),smoothstep(.0,.56,light))*value;
 if(red_world){
  vec3 clay=mix(vec3(1.34,.49,.25),vec3(1.15,.72,.453),clamp(data.g*1.35-.42,0.,1.));
  clay=mix(clay,vec3(1.,.945,.84),smoothstep(.971,.995,abs(d.y)+data.b*.009));
  ALBEDO=clay*value+vec3(.039,.017,.007);
 }
 if(altitude<16.){
  float dist=length(cross(d,vehicle));
  float shadow=(1.-smoothstep(2.,9.,dist))*(1.-smoothstep(.0,13.,altitude));
  if(eva)shadow=max(shadow,1.-smoothstep(.19,.62,length(cross(d,astronaut))));
  ALBEDO*=1.-shadow*.6;
 }
}
