shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
 vec2 d=UV*2.-1.;
 float r=length(d);
 float sweep=pow(max(0.,cos(5.*atan(d.y,d.x+.0001)+TIME*54.+r*.59)),3.);
 ALBEDO=mix(vec3(.12,.15,.17),vec3(.86,.78,.4),smoothstep(.93,.98,r));
 ALPHA=(.063+.125*sweep)*smoothstep(.12,.52,r)*(1.-smoothstep(.97,1.,r));
}
