shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint:source_color;
uniform float gloss;
uniform float light;
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
 float edge=pow(1.-clamp(abs(dot(n,VIEW)),0.,1.),4.);
 float sky=smoothstep(-.043,.18,r.y);
 float arc=exp(-abs(r.y-.13)*28.);
 float high=pow(max(0.,dot(r,normalize(vec3(.64,.36,-.71)))),65.);
 float line=smoothstep(.86,.99,cos(r.x*12.+r.z*3.))*smoothstep(.15,.43,r.y);
 float windows=smoothstep(.9,.99,cos(r.z*23.+r.x*4.))*(1.-smoothstep(.12,.32,abs(r.y)));
 float indoor=1.-step(-2500.,CAMERA_POSITION_WORLD.z);
 vec3 reflected=mix(vec3(.04,.054,.072),vec3(.39,.55,.73),sky);
 vec3 horizon=vec3(.91,.97,1.)*(arc*.13+windows*.095+line*.11+high*.68);
 horizon+=vec3(.89,.94,1.)*indoor*(line*.48+windows*.28);
 ALBEDO=tint;
 METALLIC=.37*gloss;
 CLEARCOAT=.87*gloss;
 CLEARCOAT_ROUGHNESS=.13;
 ROUGHNESS=.72-.56*gloss;
 EMISSION=tint*(light+gloss*.10)+gloss*(reflected*(.072+.52*edge)+horizon);
}
