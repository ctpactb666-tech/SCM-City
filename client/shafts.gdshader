shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,fog_disabled;
varying vec2 arc;
varying float light;
void vertex(){
 arc=vec2(VERTEX.x,VERTEX.y/12.+.5);
 vec3 p=MODEL_MATRIX[3].xyz;
 float seed=p.x*.51+p.z*.72+TIME*.4;
 vec3 side=INV_VIEW_MATRIX[0].xyz;
 p+=side*arc.x*(1.9-arc.y+.42*sin(seed));
 p+=vec3(.41,.99,-.21)*VERTEX.y;
 light=.42+.31*sin(seed);
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
 float fade=smoothstep(.0,.26,arc.y)*(1.-smoothstep(.88,1.,arc.y))*(1.-smoothstep(8.,25.,length(VERTEX)));
 ALBEDO=vec3(.43,.88,.95);
 ALPHA=.113*light*fade*pow(max(0.,1.-abs(arc.x)),2.)*smoothstep(.0,1.8,-CAMERA_POSITION_WORLD.y);
}
