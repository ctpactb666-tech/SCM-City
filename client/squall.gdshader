shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform float elapsed;
uniform float amount;
uniform float bolt;
void vertex(){ POSITION=vec4(VERTEX.xy,0.,1.); }
float hash(vec2 p){return fract(sin(dot(mod(p,1024.),vec2(23.31,73.75)))*4375.52);}
float drops(vec2 p,float scale,float speed) {
 vec2 v=vec2(p.x+p.y*.24,p.y)*vec2(scale,scale*.085);
 v.y-=elapsed*speed;
 float h=hash(floor(v));
 vec2 q=fract(v)-vec2(.1+.8*h,.48);
 return step(h,.54*amount)*(1.-smoothstep(.0,.105,abs(q.x)))*(1.-smoothstep(.02,.34,abs(q.y)));
}
void fragment(){
 vec2 uv=FRAGCOORD.xy/VIEWPORT_SIZE.y;
 uv.y=-uv.y;
 float streak=drops(uv,122.,22.)*.28+drops(uv,68.,17.)*.35;
 ALBEDO=vec3(.78,.89,1.);
 ALPHA=streak*amount+.14*bolt;
}
