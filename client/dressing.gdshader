shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec2 uv=local.xy-vec2(0.,1.43);
 vec2 p=uv*vec2(.73,.65);
 float fill=exp(-dot(p,p)*.59);
 float x=abs(uv.x);
 float edge=abs(x-1.94);
 float r=fract(x*8.6);
 float panel=step(2.04,x);
 vec3 slate=mix(vec3(.026,.054,.072),vec3(.236,.326,.348),fill);
 float relief=pow(.5+.5*cos(r*6.283),1.2);
 vec3 walnut=mix(vec3(.046,.025,.02),vec3(.201,.112,.059),relief);
 vec3 wall=mix(slate,walnut,panel);
 wall+=vec3(.229,.117,.056)*exp(-edge*8.);
 wall+=vec3(.99,.823,.551)*(1.-smoothstep(.013,.029,edge));
 float rail=abs(uv.y+1.23);
 wall+=vec3(.69,.366,.15)*exp(-rail*22.);
 ALBEDO=wall;
}
