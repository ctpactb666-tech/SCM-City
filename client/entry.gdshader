shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,fog_disabled;
uniform float intensity;
uniform float clock;
varying vec3 point;
void vertex(){point=VERTEX;}
void fragment(){
 float t=clamp((point.z+11.7)/21.,0.,1.);
 float f=.76+.13*sin(point.z*5.-clock*21.+point.x*4.)+.11*sin(point.x*15.+clock*39.);
 float lip=pow(1.-abs(dot(NORMAL,VIEW)),2.);
 ALBEDO=mix(vec3(1.,.075,.008),vec3(1.,.71,.19),f*(1.-t));
 ALPHA=intensity*f*(lip*.86+.43*(1.-t));
}
