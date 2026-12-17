shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D pigment:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D fibres:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D hessian:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
void fragment() {
	vec2 fibre=UV*vec2(2.6,3.9);
	vec3 albedo=texture(pigment,UV).rgb;
	float tooth=dot(texture(fibres,fibre).rgb,vec3(.28,.61,.11));
	float matte=1.+(tooth-.537)*.13;
	vec2 edge=min(UV,1.-UV);
	float shade=smoothstep(.0,.012,min(edge.x,edge.y));
	ALBEDO=albedo*matte*mix(.79,1.,shade);
	ROUGHNESS=.829;
	NORMAL_MAP=texture(hessian,fibre).rgb;
	NORMAL_MAP_DEPTH=.103;
	EMISSION=albedo*.199;
}

