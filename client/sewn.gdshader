shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fabric : source_color,filter_linear_mipmap;
uniform sampler2D weave : hint_normal,filter_linear_mipmap;
uniform vec3 dye : source_color;
uniform bool leather;
void fragment(){
 vec3 thread=texture(fabric,UV).rgb;
 float fade=1.-smoothstep(.004,.015,length(fwidth(UV)));
 vec2 yarn=UV*vec2(837.,672.);
 float twill=sin(yarn.x+yarn.y)*cos(yarn.y*2.);
 vec3 col=dye*thread*.91;
 float seam=1.-clamp(dot(NORMAL,VIEW),0.,1.);
 ALBEDO=col*(1.+fade*twill*.048);
 NORMAL_MAP=texture(weave,UV).rgb;
 NORMAL_MAP_DEPTH=1.;
 ROUGHNESS=leather?.47:.79;
 SPECULAR=leather?.44:.235;
 EMISSION=col*(.026+.089*seam*seam);
}
