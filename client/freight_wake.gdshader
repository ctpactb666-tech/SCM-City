shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform bool night;
void fragment() {
 float x=abs(UV.x-.5)*2.;
 float ribbon=abs(x-.36-.6*UV.y);
 float ripples=sin(UV.y*141.-TIME*5.+sin(x*42.+TIME)*3.);
 float width=(1.-smoothstep(.0,.13,ribbon))+.56*(1.-smoothstep(.16,.44+UV.y*.4,x));
 ALBEDO=night?vec3(.21,.33,.41):vec3(.76,.94,.96);
 ALPHA=clamp((.55+.21*ripples)*width*(1.-UV.y),0.,.77);
}
