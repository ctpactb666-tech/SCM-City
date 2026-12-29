shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_back,fog_disabled;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 float t=clamp(local.z/7.2,0.,1.);
 float flicker=.93+.07*sin(55.*t-46.*TIME+5.*local.x);
 float core=pow(1.-t,.58);
 ALBEDO=mix(vec3(.44,.07,.45),vec3(1.,.28,.09),core)+vec3(1.,.79,.82)*core*core;
 ALPHA=flicker*core;
}
