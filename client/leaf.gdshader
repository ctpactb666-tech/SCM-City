shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaves : filter_linear_mipmap,repeat_disable;
uniform int season=2;
uniform bool wind=true;
uniform float gust=.12;
varying vec3 tint;
varying float dist;
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 dist=distance(world,CAMERA_POSITION_WORLD);
 float f=sin(world.x*.71+world.z*.41);
 bool palm=UV.x<.5 && UV.y<.5;
 float weight=palm?2.*UV.y:1.-fract(UV.y*2.);
 if(wind && dist<95.){
  float t=TIME*(1.+gust*.71);
  float wave=sin(world.x*.48+world.z*.21+t*1.62)+.48*cos(t*2.7+world.y*.9+f);
  VERTEX.xz+=vec2(.078,.039)*weight*wave*(.51+gust*1.81)*(1.-smoothstep(68.,95.,dist));
 }
 tint=COLOR.rgb;
 if(season==0 && UV.y<.5)tint=mix(tint,vec3(.69,.78,.77),(.07+.22*weight)*(.54+.46*f));
 if(season==3 && !palm && UV.y<.5)tint=mix(tint,vec3(.79,.33,.13),.44+.38*f);
}
void fragment(){
 vec4 card=texture(leaves,UV);
 // Hard coverage keeps the branches in the opaque pass, including shadows.
 if(card.a < mix(.47,.19,smoothstep(18.,136.,dist))) discard;
 vec3 color=tint*clamp(card.r/max(.1,card.a),.24,1.12);
 vec3 up=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
 NORMAL=normalize(faceforward(NORMAL,-VIEW,NORMAL)+.64*up);
 ALBEDO=color;
 EMISSION=color*.061;
 ROUGHNESS=.89;
 SPECULAR=.13;
}

