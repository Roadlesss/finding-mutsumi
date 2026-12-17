shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D drawing : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D sheet_tone : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_rough : filter_linear_mipmap_anisotropic,repeat_enable;
varying float front;
void vertex() {
	// The eased outer lip shares normals with the flat panel. Height is
	// constant on all three vertices of every printed face, including its rim.
	front = step(.0069,VERTEX.z);
}
void fragment() {
	vec2 q=UV*vec2(.81,.45)+vec2(.08,.1);
	vec3 raw=texture(sheet_tone,q).rgb;
	vec3 normal=texture(sheet_normal,q).xyz;
	float grit=texture(sheet_rough,q).r;
	float dust=dot(texture(sheet_tone,q*9.2).rgb,vec3(.213,.714,.073));
	vec4 mark=texture(drawing,UV);
	float grain=clamp((dust-.17)*.85+.90,.55,1.);
	float face=step(.9999,front);
	float weight=clamp(mark.a*grain*face,0.,1.);
	vec3 stone=vec3(.014,.065,.054)*clamp(dot(raw,vec3(.86,3.96,.68)),.62,1.43);
	ALBEDO=mix(stone,mark.rgb,weight);
	EMISSION=mark.rgb*.21*weight;
	ROUGHNESS=mix(.69+.19*grit,.921,weight);
	SPECULAR=.159;
	mat3 object_to_view=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	vec3 facing=mix(NORMAL,object_to_view[2],face);
	NORMAL=normalize(facing+object_to_view*vec3(normal.xy*2.-1.,0.)*.12);
}
