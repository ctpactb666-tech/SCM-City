shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
varying vec3 norm;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform float tide;
uniform float elapsed;
uniform float strength=.18;
float fb(vec2 uv){return texture(field,uv).r;}
void vertex(){
 p=VERTEX;
 norm=NORMAL;
}
void fragment(){
 vec3 n=normalize(norm);
 vec2 uv=p.xz+vec2(.31,.67)*p.y;
 float mac=fb(uv*.017);
 float mid=fb(uv*.12+mac*.1);
 float fine=fb(uv*1.52);
 float near_lod=1.-smoothstep(26.,76.,length(VERTEX));
 float damp=tide-.43+.075*sin(elapsed*1.62+p.x*.39)+strength*.25;
 vec3 tint;
 float wet=1.-smoothstep(-.1,.64,p.y-damp+.22*(mid-.5));
 float relief=0.;
 if(COLOR.a>.86){
  // Wind-combed sand, fragments of shell, and a darker band above the waterline.
  float ridge=sin(uv.y*33.+1.47*uv.x+9.*mid+3.*mac);
  float shelf=sin(uv.y*9.+3.*mac);
  float shells=smoothstep(.72,.86,fine+.09*mid)*near_lod;
  tint=mix(vec3(.77,.602,.427),vec3(.997,.895,.729),mac*.6+.32*mid+.14*ridge*near_lod);
  tint*=.913+.136*fine+.029*shelf;
  tint=mix(tint,vec3(.99,.961,.92),shells);
  tint=mix(tint,vec3(.21,.17,.126),smoothstep(.72,.84,1.-fine)*near_lod*.61);
  relief=near_lod*(.028*ridge+.18*(fine-.5));
 }else if(COLOR.a>.6){
  tint=mix(vec3(.173,.281,.123),vec3(.572,.628,.265),mac*.63+.36*mid);
  tint*=.78+.43*fine;
  relief=near_lod*(fine-.5)*.24;
 }else{
  // Strata twist across each outcrop. The texture projection also covers vertical faces.
  float layer=p.y+.093*p.x-.082*p.z+.74*mac+.16*mid;
  float seam=abs(fract(layer*1.14)-.5);
  float cleft=1.-smoothstep(.018,.064+fwidth(layer)*.9,seam);
  float strata=fb(vec2((uv.x-.43*uv.y)*.055,layer*.34)+.054*mid);
  float vein=smoothstep(.59,.79,mid*.72+fine*.28);
  float fracture=smoothstep(.0,.13,abs(mid-.43));
  tint=mix(vec3(.328,.302,.272),vec3(.893,.803,.662),.44*strata+.41*mac+.24*mid);
  tint*=.81+.22*fine+.10*vein-.19*cleft-.08*(1.-fracture);
  tint*=.89+.31*(COLOR.r-.46);
  tint=mix(tint,vec3(.215,.284,.146),smoothstep(.64,.82,mac+.21*mid)*smoothstep(.39,.91,n.y)*smoothstep(2.,6.,p.y));
  relief=.29*(strata-.5)+.25*(mid-.5)+near_lod*(.21*(fine-.5)-.085*cleft);
 }
 NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(n+vec3(relief,.12*(mid-.5),-.71*relief)));
 ALBEDO=tint*mix(vec3(1.),vec3(.61,.659,.704),wet);
 ROUGHNESS=.904-.66*wet;
 SPECULAR=.15+.32*wet;
}
