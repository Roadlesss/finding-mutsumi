shader_type spatial;
render_mode depth_draw_opaque, cull_back;
stencil_mode write, compare_always, 7;
uniform sampler2D emulsion : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D tooth : filter_linear_mipmap,repeat_enable;
uniform float tint = 0.;
uniform float wind = .0;

void fragment(){
	vec4 sheet=texture(emulsion,UV);
	if (sheet.a<.18) discard;
	vec3 paper=texture(tooth,UV*vec2(2.82,1.64)).rgb;
	float gold=smoothstep(.46,.87,UV.x)*pow(max(.0,1.-UV.y),.87);
	float light=sin((UV.x*.847+UV.y*.32)*3.27+wind);
	float border=smoothstep(.482,.5,max(abs(UV.x-.5),abs(UV.y-.5)));
	vec3 pigment=sheet.rgb*vec3(1.021,.984,.95);
	pigment=mix(pigment,vec3(.95,.794,.658),.013+border*.061+.071*gold*tint);
	ALBEDO=pigment*.173;
	EMISSION=pigment*(.634+light*.023)+vec3(.039,.026,.021)*gold*tint;
	NORMAL_MAP=paper;
	NORMAL_MAP_DEPTH=.146;
	ROUGHNESS=.543+paper.r*.231;
	SPECULAR=.135;
}
