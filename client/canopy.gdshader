shader_type spatial;
render_mode cull_disabled;
uniform sampler2D diffuse : source_color,filter_linear_mipmap,repeat_enable;
uniform int season=2;
uniform float gust=.15;
uniform bool leaves=true;
varying float height;
varying float dist;
varying float phase;
void vertex(){
 vec3 centre=MODEL_MATRIX[3].xyz;
 height=clamp(VERTEX.y*.1,0.,1.);
 dist=length(centre-CAMERA_POSITION_WORLD);
 phase=fract(sin(dot(centre.xz,vec2(.237,.093)))*83.7);
 float wave=sin(TIME*1.6+phase*6.)+.26*sin(TIME*2.7+phase*26.);
 VERTEX.xz+=wave*height*height*vec2(.18,.1)*(.31+gust)*(1.-smoothstep(45.,160.,dist));
}
void fragment(){
 vec4 texel=texture(diffuse,UV);
 if(leaves && texel.a<mix(.33,.096,smoothstep(29.,148.,dist)))discard;
 vec3 c=texel.rgb;
 if(leaves){
  c*=vec3(.93+phase*.18,1.19,.994)*(1.02+height*.48);
  if(season==0)c=mix(c,vec3(.619,.719,.775),smoothstep(.41,.89,height+texel.g*.42)*.74);
  if(season==3)c=mix(c,vec3(.67,.183,.043)*(.224+texel.g),phase);
  EMISSION=c*.119;
 }else c*=.81;
 ALBEDO=c;
 vec3 n=faceforward(NORMAL,-VIEW,NORMAL);
 NORMAL=normalize(n+mat3(VIEW_MATRIX)*vec3(0.,leaves?.76:.04,0.));
 SPECULAR=.11;
 ROUGHNESS=.92;
}
