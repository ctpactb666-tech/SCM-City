shader_type spatial;
render_mode cull_disabled;
uniform sampler2D diffuse : source_color, filter_linear_mipmap;
uniform vec3 jacket : source_color;
uniform vec3 denim : source_color;
uniform vec3 footwear : source_color;
uniform bool original;
void fragment() {
	vec3 base=texture(diffuse,UV).rgb;
	float amount=smoothstep(.04,.19,base.r-base.g*1.65)*COLOR.r;
	float luminance=dot(base,vec3(.30,.58,.12));
	vec3 dyed=mix(base,denim*min(1.6,luminance*19.0),COLOR.g);
	dyed=mix(dyed,footwear*min(1.4,luminance*2.5),COLOR.b);
	if (!original) dyed=mix(dyed,jacket*min(1.7,base.r*3.1),amount);
	ALBEDO=dyed;
	ROUGHNESS=.75;
}
