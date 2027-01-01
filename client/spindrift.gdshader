shader_type spatial;
render_mode cull_disabled,unshaded,shadows_disabled;
uniform float strength;
varying float mist;
void vertex(){
 float x=floor(VERTEX.x*2.)*.5;
 float seed=fract(sin(x*1.72)*439.);
 float u=fract(TIME*.32+.09*sin(x*.31)+.17*seed);
 float lift=4.*u*(1.-u);
 VERTEX.y+=lift*(.54+seed*1.47)*(1.+strength*2.);
 VERTEX.z-=u*(2.45+seed);
 VERTEX.x+=sin(x*42.)*.52*u;
 mist=smoothstep(.0,.17,u)*(1.-smoothstep(.48,1.,u));
}
void fragment(){ ALBEDO=vec3(.86,.95,1.); ALPHA=.78*mist; }
