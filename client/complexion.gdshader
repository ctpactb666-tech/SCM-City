shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin_map : source_color,filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal,filter_linear_mipmap;
uniform vec3 roots : source_color=vec3(.142,.091,.077);
uniform bool override_cut=false;
void fragment(){
 vec3 s=texture(skin_map,UV).rgb;
 // Both eyes share the same island on the original character atlases.
 float eyes=step(.207,UV.x)*step(UV.x,.329)*step(.86,UV.y);
 float brown=override_cut?COLOR.r:0.;
 float sat=dot(s,vec3(.29,.57,.14));
 vec3 base=mix(s,vec3(sat),.037)*vec3(.986,.965,.957);
 float nape=override_cut?COLOR.g*(1.-smoothstep(.016,.099,s.r)):0.;
 brown=max(brown,nape);
 float border=pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),3.);
 ALBEDO=mix(base,roots*(.54+sat*.6),brown);
 NORMAL_MAP=texture(normal_tex,UV).rgb;
 NORMAL_MAP_DEPTH=mix(.61,.35,eyes);
 SPECULAR=.27+.41*eyes;
 ROUGHNESS=mix(.62+.16*brown,.213,eyes);
 EMISSION=(.037+border*.046)*ALBEDO*vec3(1.,.76,.66)+.22*nape*roots;
 // Small reflection of the softbox on the wet surface of the eye.
 float spot=pow(max(0.,dot(normalize(NORMAL),normalize(vec3(-.25,.36,.91)))),88.);
 EMISSION+=eyes*spot*.225;
}
