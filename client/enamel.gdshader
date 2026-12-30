shader_type spatial;
render_mode cull_disabled;
uniform bool service=false;
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
 float edge=pow(1.-abs(dot(n,VIEW)),3.);
 float glass=step(COLOR.r*1.8,COLOR.b);
 float sky=smoothstep(-.072,.22,r.y);
 float ribbon=pow(max(0.,cos(11.*r.x+3.*r.z)),24.)*smoothstep(.15,.43,r.y);
 float line=exp(-abs(r.y-.11)*27.);
 vec3 base=COLOR.rgb;
 float body=step(.295,max(base.r,base.b))*step(.096,abs(base.r-base.b))*(1.-step(.89,base.r)*(1.-step(.15,base.g)));
 ALBEDO=service ? mix(base,vec3(.48,.57,.65),body) : base;
 CLEARCOAT=.72;
 CLEARCOAT_ROUGHNESS=.14;
 METALLIC=.32;
 ROUGHNESS=.23;
 EMISSION=ALBEDO*.07+(.115+.42*edge+.11*glass)*mix(vec3(.029,.032,.048),vec3(.43,.58,.76),sky)+vec3(.83,.9,1.)*(line*.15+ribbon*.33);
}
