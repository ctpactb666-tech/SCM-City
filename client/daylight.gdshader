shader_type sky;
// The cloud field is sampled from the same world direction on the sea and sky.
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform vec3 sky_top_color : source_color=vec3(.17,.48,.75);
uniform vec3 sky_horizon_color : source_color=vec3(.9,.89,.76);
uniform vec3 ground_horizon_color : source_color=vec3(.5,.71,.83);
uniform vec3 solar=vec3(.43,.64,.62);
uniform vec4 state=vec4(.13,0.,0.,0.); // cloud cover, dusk, darkness, time
uniform bool reduced=false;
float star(vec2 q){
 vec2 cell=floor(q);
 vec3 h=fract(cell.xyx*vec3(.1031,.11369,.13787));
 h+=dot(h,h.yzx+19.19);
 float mag=fract((h.x+h.y)*h.z);
 return smoothstep(.978,1.,mag)*(1.-smoothstep(.0,.24,length(fract(q)-.5)));
}
void sky(){
 vec3 ray=EYEDIR;
 float y=max(ray.y,0.);
 float cover=state.x, dusk=state.y, night=state.z;
 float vis=(1.-night)*(1.-cover*.82);
 float light=clamp(dot(ray,solar),.0,1.);
 vec3 horizon=mix(vec3(.75,.833,.865),sky_horizon_color,.32+.65*max(max(night,dusk),cover));
 vec3 base=mix(horizon,sky_top_color,1.-exp(-y*3.1));
 base=mix(base,ground_horizon_color,smoothstep(.0,.18,-ray.y));
 vec3 gold=mix(vec3(1.,.92,.75),vec3(1.,.48,.21),dusk);
 base+=gold*vis*(.16*pow(light,7.)+.39*pow(light,103.));
 if(!AT_CUBEMAP_PASS && ray.y>-.025){
  vec2 cloud_plane=ray.xz/(y+.103);
  vec2 drift=vec2(.00089,.00039)*state.w;
  vec2 uv=cloud_plane*vec2(.167,.18)+drift;
  float primary=texture(field,uv).r;
  float grain=texture(field,uv*2.7-drift*.54).r;
  float density=.68*primary+.32*grain;
  float cl=smoothstep(.505-.31*cover,.74-.19*cover,density);
  vec2 delta=(solar.xz-ray.xz*solar.y)*.031;
  float shade=texture(field,uv+delta).r;
  float bank=cl*(1.-exp(-y*23.));
  float rim=clamp(.65+(primary-shade)*1.8-.51*cl,0.,1.);
  vec3 clouds=mix(vec3(.63,.729,.82),vec3(1.,.99,.963),rim);
  clouds=mix(clouds,mix(vec3(.34,.26,.45),vec3(1.,.66,.35),rim),dusk);
  clouds=mix(clouds,vec3(.045,.065,.132)+vec3(.11)*rim,night);
  clouds=mix(clouds,vec3(.12,.166,.22)+vec3(.37)*rim,smoothstep(.32,1.,cover)*(.78-.42*night));
  if(!reduced){
   float veil=smoothstep(.53,.86,texture(field,cloud_plane*vec2(.084,.44)+grain*.069+drift*.51).r);
   base+=vis*vec3(.18,.16,.14)*veil*smoothstep(.018,.28,y);
   if(night>.2)base+=star(ray.xz/(ray.y+.86)*218.)*night*.65;
  }
  base+=gold*vis*(.68*pow(light,1200.)+1.9*smoothstep(.99986,.99996,light));
  base=mix(base,clouds,bank*.97);
  base+=gold*vis*(1.-bank)*bank*pow(light,6.);
 }
 COLOR=max(vec3(.001),base);
}
