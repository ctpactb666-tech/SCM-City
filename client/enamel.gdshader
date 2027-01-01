shader_type spatial;
render_mode cull_disabled;
uniform bool service=false;
uniform vec4 lacquer:source_color=vec4(0.);
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
 float edge=pow(1.-clamp(abs(dot(n,VIEW)),0.,1.),3.);
 float panel=1.-step(.75,COLOR.a);
 vec3 base=mix(COLOR.rgb,lacquer.rgb,panel*lacquer.a);
 float glass=step(base.r*3.2,base.b)*(1.-panel);
 float body=panel;
 float indoor=1.-step(-2500.,CAMERA_POSITION_WORLD.z);
 float sky=smoothstep(-.072,.22,r.y);
 float ribbon=pow(max(0.,cos(11.*r.x+3.*r.z)),24.)*smoothstep(.15,.43,r.y);
 float horizon=exp(-abs(r.y-.11)*22.);
 float strip=exp(-abs(r.y-.52)*15.)*smoothstep(.34,.85,cos(r.z*6.));
 float bars=smoothstep(.86,.99,cos(14.*r.x-9.*r.z))*smoothstep(-.25,.25,r.y);
 float hot=pow(max(0.,dot(r,normalize(vec3(.64,.36,-.71)))),55.);
 vec3 studio=mix(vec3(.016,.022,.038),vec3(.39,.55,.72),sky);
 studio+=vec3(.86,.95,1.)*(horizon*.22+ribbon*.48+strip*.49+bars*.24+hot*.88);
 ALBEDO=service ? mix(base,vec3(.48,.57,.65),body) : base;
 float gloss=max(body+glass,step(.49,base.g)*.55);
 CLEARCOAT=.82*gloss;
 CLEARCOAT_ROUGHNESS=.14;
 METALLIC=.28*gloss;
 ROUGHNESS=.66-.48*gloss;
 EMISSION=ALBEDO*(.091+indoor*.27+step(.92,base.b)*.54)+studio*(.028+gloss*(.166+.52*edge+.08*indoor));
}
