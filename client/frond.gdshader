shader_type spatial;
render_mode cull_disabled;
varying float glow;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float t=TIME*1.21+.53*p.z+.21*p.x;
 float u=max(0.,VERTEX.y);
 vec2 flow=vec2(.13*sin(t+u)+.061*sin(2.5*t+u),.084*cos(t-.77*u));
 VERTEX+=transpose(mat3(MODEL_MATRIX))*vec3(flow.x,0.,flow.y)*u;
 glow=u*(.056+.028*sin(3.*t));
}
void fragment(){
 NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
 ALBEDO=COLOR.rgb;
 EMISSION=COLOR.rgb*(.18+glow*2.4);
 ROUGHNESS=.66;
}
