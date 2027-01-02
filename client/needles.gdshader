shader_type spatial;
render_mode cull_disabled;
uniform sampler2D bough : filter_linear_mipmap,repeat_disable;
uniform int season=2;
uniform float gust=.18;
uniform bool wind;
varying float shade;
varying float dist;
varying float height;
void vertex(){
 vec3 centre=MODEL_MATRIX[3].xyz;
 dist=length(centre-CAMERA_POSITION_WORLD);
 shade=fract(sin(dot(centre.xz,vec2(.0031,.07861)))*73.49);
 height=VERTEX.y*.1;
 if(wind && dist<130. && UV.x>0.){
  float t=TIME*(1.+gust);
  float phase=centre.x*.67+centre.z*.39;
  float sway=sin(t+phase)+.25*sin(t*2.1+phase*.4);
  VERTEX.xz+=sway*vec2(.114,.077)*height*height*(.45+gust*1.6)*(1.-smoothstep(80.,130.,dist));
 }
}
void fragment(){
 vec4 texel=texture(bough,UV);
 bool bark=UV.x<.0;
 if(!bark && texel.a<mix(.48,.16,smoothstep(21.,211.,dist)))discard;
 vec3 up=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
 vec3 n=faceforward(NORMAL,-VIEW,NORMAL);
 float detail=clamp(texel.r/max(.1,texel.a),.05,1.);
 vec3 dye=mix(vec3(.032,.118,.074),vec3(.156,.286,.103),shade)*(.48+.69*height);
 if(season==0)dye=mix(dye,vec3(.792,.863,.911),smoothstep(.59,.954,detail+.086*height));
 ALBEDO=bark?vec3(.137,.079,.044):dye*(.28+detail);
 NORMAL=normalize(n+up*(bark?.05:.56));
 ROUGHNESS=.946;
 SPECULAR=.13;
}
