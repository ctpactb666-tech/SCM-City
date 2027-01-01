shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
uniform sampler2D field: repeat_enable,filter_linear_mipmap;
uniform float lamps;
void vertex(){p=VERTEX;}
void fragment(){
 vec2 uv=p.xz;
 float t=TIME;
 vec2 uv1=uv*vec2(.043,.164)+vec2(.013,.079)*t;
 vec2 uv2=uv*vec2(.188,.074)+vec2(.053,-.04)*t;
 vec2 wave=vec2(texture(field,uv1).r,texture(field,uv2).r)-.5;
 float glint=1.-smoothstep(.0,.053,abs(wave.x+wave.y));
 vec2 joint=abs(fract((uv+wave*.18)*5.5)-.5);
 float tile=smoothstep(.43,.50,max(joint.x,joint.y));
 float edge=max(abs(abs(p.x)-7.7)/4.93,abs(p.z-10.84)/2.58);
 vec3 n=normalize(mat3(VIEW_MATRIX)*vec3(wave.x*.29,1.,wave.y*.32));
 float fres=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
 vec3 water=mix(vec3(.013,.369,.426),vec3(.156,.784,.813),edge*.49+.21+.31*wave.y);
 water+=vec3(.18,.31,.29)*(.73*glint+.22*tile);
 NORMAL=n;
 ALBEDO=mix(water,vec3(.76,.876,.955),fres*.73);
 EMISSION=water*lamps*(.62+.54*smoothstep(.53,1.,edge));
 SPECULAR=.66;
 ROUGHNESS=.087;
}

