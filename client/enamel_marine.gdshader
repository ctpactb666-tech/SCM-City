shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
varying vec3 wp;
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
 float shine=glass?.44:.09;
 if(teak){
  float grain=sin(local.x*193.+sin(local.z*8.6+local.x*47.)*.5);
  c*=.93+.055*grain+.047*sin(local.x*67.);
  shine=.03;
 }
 ALBEDO=mix(c,env,clamp(shine+.34*fresnel,0.,.76));
 ROUGHNESS=teak?.44:(glass?.09:.19);
 METALLIC=glass?.55:.21;
 SPECULAR=.65;
}
