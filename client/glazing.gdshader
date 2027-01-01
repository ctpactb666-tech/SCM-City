shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never;
uniform sampler2D field: repeat_enable,filter_linear_mipmap;
uniform float lamps;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec3 ray=normalize(world-CAMERA_POSITION_WORLD);
 vec3 r=reflect(ray,vec3(.0,.0,1.));
 float sky=smoothstep(-.19,.25,r.y);
 float haze=texture(field,r.xy*.56+vec2(0.,.17)).r;
 vec3 day=mix(vec3(.068,.175,.192),vec3(.38,.614,.82)+.196*haze,sky);
 float rim=pow(1.-abs(ray.z),3.);
 float detail=fract(world.x*.67+world.y*.31);
 ALBEDO=mix(day,vec3(.086,.155,.244),lamps)+vec3(.08,.063,.051)*step(.94,detail);
 ALPHA=(.094+.19*sky+.34*rim)*(1.-lamps*.58);
}

