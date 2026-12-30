shader_type spatial;
render_mode cull_disabled;
varying vec3 model_p;
varying vec3 axis_n;
void vertex(){model_p=VERTEX;axis_n=abs(NORMAL);}
void fragment(){
 vec2 uv=vec2(axis_n.x>axis_n.y?model_p.y:model_p.x,axis_n.z>.83?model_p.y:model_p.z);
 float dark=1.-smoothstep(-1.32,-.87,model_p.y);
 vec2 grid=uv*mix(vec2(1.02,.58),vec2(4.5,3.8),dark);
 vec2 size=max(fwidth(grid),vec2(.0001));
 vec2 joint=abs(fract(grid-.5)-.5)/size;
 float seam=(1.-smoothstep(.0,.91,min(joint.x,joint.y)))*(1.-smoothstep(.06,.35,max(size.x,size.y)));
 vec3 base=mix(COLOR.rgb,vec3(.076,.097,.135),dark*.84);
 float glancing=pow(1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.),3.);
 float edge=clamp((mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y+.16,.0,1.);
 ALBEDO=base*(1.-seam*.46);
 METALLIC=.28;
 ROUGHNESS=.29+.21*dark+seam*.18;
 EMISSION=mix(vec3(.032,.05,.083),vec3(.39,.55,.74),edge)*(.09+glancing*.31);
}
