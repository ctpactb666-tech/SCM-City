shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,fog_disabled;
varying vec3 local;
uniform float clock;
void vertex(){
 local=VERTEX;
 float t=VERTEX.z/7.2;
 VERTEX.xy*=1.+t*.08*sin(48.*t-clock*30.+VERTEX.x*3.);
}
void fragment(){
 float t=clamp(local.z/7.2,0.,1.);
 float flicker=.84+.1*sin(65.*t-47.*clock+6.*local.x)+.06*cos(22.*local.y-23.*clock);
 float shock=pow(.5+.5*cos(t*37.-clock*4.),3.);
 float core=pow(1.-t,.71);
 float fresnel=abs(dot(NORMAL,VIEW));
 ALBEDO=mix(vec3(.27,.055,.51),vec3(.056,.41,1.),core)+vec3(1.,.87,.69)*core*core*(.84+shock);
 ALPHA=flicker*core*(.36+.44*fresnel+.26*shock);
}
