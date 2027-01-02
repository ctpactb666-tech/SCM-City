shader_type spatial;
render_mode cull_disabled;
uniform vec3 shade : source_color;
void fragment(){
 // UV.x follows the lock around the scalp, UV.y runs from root to tip.
 float x=UV.x+.007*sin(UV.y*5.7+UV.x*39.)+.0038*sin(UV.y*8.+UV.x*85.);
 float fibre=.36*sin(x*296.)+.23*sin(x*659.+1.9)+.15*sin(x*1401.);
 float fine=1.-smoothstep(.0012,.0038,fwidth(x));
 float t=clamp(.794+.128*fibre+.078*sin(65.*x)+.057*fine*cos(x*3630.)-.18*smoothstep(.86,1.,UV.y),.28,1.);
 vec3 n=faceforward(NORMAL,-VIEW,NORMAL);
 float rim=pow(clamp(1.-dot(n,VIEW),0.,1.),2.);
 float sheen=pow(max(0.,dot(n,normalize(vec3(-.26,.53,.80)))),4.);
 vec3 base=shade*COLOR.rgb*t;
 ALBEDO=base;
 NORMAL=normalize(n+vec3(.039*fibre,.025*fibre,.0));
 ROUGHNESS=.55-fibre*.069;
 SPECULAR=.26;
 EMISSION=(.049*rim+.037*sheen)*(.48+fibre*.29)*(vec3(.64,.59,.56)+base);
}
