shader_type spatial;
render_mode unshaded;
void fragment(){
 vec2 uv=UV;
 float t=TIME;
 float sun=.5+.3*sin(t*.23);
 vec3 c=mix(vec3(.015,.16,.43),vec3(1.,.35,.13),uv.y*1.81);
 float dist=length((uv-vec2(sun,.34))*vec2(1.78,1.));
 c+=vec3(.99,.88,.38)*(1.-smoothstep(.105,.114,dist));
 float x=uv.x*9.+t*.32;
 float ridge=.47+.03*sin(x*2.)-.075*sin(x*.93)+.02*sin(x*6.);
 if(uv.y>ridge)c=vec3(.05,.13,.24);
 if(uv.y>.56){
  float shimmer=sin(uv.y*221.+3.*sin(uv.x*17.+t)+t*3.);
  c=mix(vec3(.02,.38,.53),vec3(.01,.08,.28),uv.y-.54)+vec3(1.,.42,.09)*smoothstep(.6,.9,shimmer)*(1.-smoothstep(.0,.27,abs(uv.x-sun)));
  vec2 b=uv-vec2(fract(.068*t),.77+.013*sin(4.*t));
  if(abs(b.x)<.06-b.y*.62 && b.y<.03 && b.y>0.)c=vec3(.018,.04,.067);
  if(b.x>0. && b.x<.058+b.y*.34 && b.y<-.01)c=vec3(.98,.91,.71);
 }
 if(uv.x<.15 && uv.x>.04 && uv.y>.07 && uv.y<.103)c=vec3(.96,.97,.99);
 ALBEDO=c;
}
