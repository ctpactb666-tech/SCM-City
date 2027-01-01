shader_type spatial;
render_mode cull_disabled;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform float lamps;
varying vec3 local_p;
varying vec3 normal_v;
varying vec3 world_p;
void vertex(){
 local_p=VERTEX;
 normal_v=NORMAL;
 world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float grain(vec2 uv){return texture(field,uv).r;}
void fragment(){
 vec3 n=normalize(normal_v);
 vec3 p=local_p;
 vec3 c=COLOR.rgb;
 float kind=COLOR.a;
 vec2 tile=abs(n.y)>.75?p.xz:vec2(abs(n.z)>.65?p.x:p.z,p.y);
 float fleck=grain(tile*.43);
 float local_detail=1.-smoothstep(42.,86.,length(VERTEX));
 float wood=step(c.b*1.6,c.r)*step(.26,c.r)*step(c.g*1.2,c.r);
 float gloss=.21;
 vec3 glow=vec3(0.);
 float fine=grain(tile*vec2(4.,.123)+vec2(.73*fleck,0.));
 if(kind<.15){
  // Lawns share the same noise origin as the hillside at the property line.
  vec2 lawn=world_p.xz+vec2(.31,.67)*world_p.y;
  float t=grain(lawn*.017);
  c=mix(vec3(.173,.281,.123),vec3(.572,.628,.265),t*.63+.36*grain(lawn*.12+t*.1));
  c*=.78+.43*grain(lawn*1.52);
  c*=.96+.037*sin(lawn.y*1.29+lawn.x*.31);
  c*=1.-.28*(1.-smoothstep(.0,1.3,abs(p.z-14.)))*(1.-smoothstep(11.,13.,abs(p.x)));
 }else if(kind<.25){
  // Tinted upper-storey glass, slim mullions and recessed blinds.
  vec3 ray=normalize(CAMERA_POSITION_WORLD-world_p);
  float reflection=grain(vec2(ray.x+.013*p.x,ray.y+.021*p.y)*.52);
  float open=smoothstep(.04,.31,fract(p.x*.281));
  float slats=smoothstep(.75,.91,fract(p.y*6.));
  float top=smoothstep(4.76,8.35,p.y);
  c=mix(vec3(.047,.132,.197),vec3(.42,.58,.647),.62*reflection+.32*top);
  c*=.91+.09*open-.088*slats*local_detail;
  glow=mix(c*.21,vec3(1.,.616,.281)*(.19+.51*top)*(.85-.19*slats)*(.72+.28*open),lamps);
  gloss=.86;
 }else if(kind<.35){
  c*=.81+.22*fine;
  c=mix(c,vec3(1.,.881,.648),step(.87,fract(p.y*.465))*.43);
  glow=c*lamps*.41;
 }else if(kind<.46){
  glow=c*(.29+1.6*lamps);
 }else if(kind<.56){
  // Diamond weave with border.
  vec2 edge=abs(p.xz-vec2(0.,1.))/vec2(3.,2.);
  float r=max(edge.x,edge.y);
  float lattice=abs(fract((tile.x+tile.y)*1.37)-.5)+abs(fract((tile.x-tile.y)*1.37)-.5);
  c=mix(vec3(.685,.572,.431),vec3(.254,.353,.36),step(.38,lattice)*.53);
  if(r>.87)c=vec3(.242,.342,.336)+.37*step(.5,fract(r*24.));
 }else if(wood>.5){
  vec2 board=abs(n.y)>.75?tile.yx:tile;
  float band=fract(board.x*3.84);
  float knot=grain(board*vec2(1.86,.095)+vec2(.043*fleck,.06*fleck));
  float line=smoothstep(.018,.056,band);
  c*=(.73+.39*knot+.17*fine)*mix(.69,1.,line);
  gloss=.38;
 }else{
  c*=.95+.10*fleck;
  if(c.r>.61 && abs(n.y)>.92 && p.y<.3 && p.z>7.){
   vec2 f=abs(fract(tile*vec2(.54,.91))-.5);
   c*=1.-.148*smoothstep(.486,.5,max(f.x,f.y))*local_detail;
  }
 }
 // Baked contact and cove illumination without an omni light per window.
 float x=abs(p.x);
 float z=abs(p.z);
 float room=(1.-smoothstep(6.78,7.23,z))*(1.-smoothstep(4.05,4.35,p.y))*(1.-smoothstep(9.95,12.12,x));
 float edge=1.-smoothstep(.0,1.33,min(abs(6.91-z),abs(4.04-p.y)));
 float bed=length(max(abs(vec2(x-9.,p.z+4.58))-vec2(1.,1.73),vec2(.0)));
 float shadow=1.-(1.-smoothstep(.0,1.12,bed))*.39*(1.-step(.4,p.y));
 float tv=1./(1.+.84*(p.z+6.46)*(p.z+6.46)+.21*pow(max(x-2.32,0.),2.));
 float lamp=1./(1.+.066*dot(p.xz,p.xz));
 vec3 warm=vec3(1.,.712,.442);
 glow+=room*c*(.123+.72*lamp*lamps)*warm+room*tv*vec3(.14,.099,.063);
 c*=mix(1.,shadow*(1.-edge*.24),room);
 if(p.z>6.98 && p.z<9.78 && p.y<4.2)glow+=warm*lamps*c*.58/(1.+abs(4.-p.y));
 ALBEDO=c;
 EMISSION=glow;
 SPECULAR=.21+gloss*.43;
 ROUGHNESS=.97-gloss;
}

