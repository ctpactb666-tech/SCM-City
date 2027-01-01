shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
varying vec3 wp;
uniform vec3 solar=vec3(.39,.61,.58);
uniform vec4 climate;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
void vertex(){
 local=VERTEX;
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 c=COLOR.rgb;
 vec3 look=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz);
 float fresnel=pow(1.-clamp(abs(dot(n,VIEW)),0.,1.),3.);
 float wave=sin(5.3*wp.x+1.12*wp.z+TIME*2.7)+sin(4.2*wp.z+1.7*wp.x-TIME);
 float horizon=smoothstep(-.044,.12,look.y+wave*.018);
 vec3 env=mix(vec3(.029,.24,.31)*(.78+.14*wave),mix(vec3(.94,.94,.87),vec3(.11,.41,.69),smoothstep(.0,.68,look.y)),horizon);
 bool teak=c.r>c.g*1.33 && c.g>c.b*1.15 && c.r<.76;
 bool glass=distance(c,vec3(.125,.286,.361))<.042;
 bool bright=distance(c,vec3(.72,.81,.84))<.037;
 float shine=glass?.49:(bright?.41:.106);
 float clouds=texture(field,look.xz/(max(.0,look.y)+.103)*vec2(.167,.18)+vec2(.00089,.00039)*climate.w).r;
 env=mix(env,vec3(.86,.897,.92),.54*horizon*smoothstep(.48,.77,clouds));
 vec3 solar_color=mix(vec3(1.,.948,.841),vec3(1.,.54,.21),climate.y);
 env=mix(env,env*solar_color,climate.y);
 float sky_energy=(1.-climate.z*.86)*(1.-climate.x*.61);
 float glint=pow(clamp(dot(look,solar),.0,1.),213.);
 float dapple=smoothstep(.46,.79,texture(field,wp.xz*.19+vec2(.02*climate.w,.07*wave)).r);
 vec3 bounced=vec3(.076,.384,.395)*dapple*(1.-smoothstep(-.21,1.14,wp.y))*(.36+.14*wave);
 EMISSION=(bounced+env*(.064+.36*fresnel)*shine+solar_color*(.15+shine)*glint)*sky_energy;
 if(teak){
  float grain=sin(local.x*193.+sin(local.z*8.6+local.x*47.)*.5);
  c*=.93+.055*grain+.047*sin(local.x*67.);
  shine=.03;
 }
 ALBEDO=mix(c,env,clamp(shine+.34*fresnel,0.,.76));
 ROUGHNESS=teak?.44:(glass?.09:.19);
 METALLIC=glass?.55:(bright?.72:.16);
 SPECULAR=.65;
}
