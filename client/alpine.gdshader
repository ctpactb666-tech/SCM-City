shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
varying float slope;
uniform sampler2D rock:repeat_enable, filter_linear_mipmap;
uniform float snowline;
void vertex(){
 p=VERTEX;
 slope=NORMAL.y;
}
void fragment(){
 vec2 uv=p.xz+vec2(.31,-.59)*p.y;
 float grain=texture(rock,uv*.0043).r;
 float strata=texture(rock,vec2(uv.x+.33*uv.y,p.y*3.+uv.x*.46)*.0023).r;
 float mask=smoothstep(-16.,12.,p.y-snowline+87.*(grain-.5)+185.*(slope-.79));
 vec3 base=mix(vec3(.21,.245,.286),vec3(.57,.489,.411),strata)*(.52+.84*grain);
 vec3 ice=mix(vec3(.5,.71,.83),vec3(.95,.97,1.),smoothstep(.24,.87,grain+.25*slope));
 ALBEDO=mix(base,ice,mask);
 ROUGHNESS=.89-.3*mask;
}
