shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D print_ink:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D paper:filter_linear_mipmap_anisotropic,repeat_enable;
void fragment(){
	vec3 art=texture(print_ink,UV).rgb;
	float pos=abs(UV.x-.5);
	float deckle=texture(paper,UV*vec2(1.8,2.7)).r;
	vec3 print_col=art*vec3(1.,.973,.945)*(.902+.14*deckle);
	float pool=(1.-smoothstep(.01,.99,UV.y))*(1.-smoothstep(.17,.87,pos));
	vec3 ray=reflect(-VIEW,NORMAL);
	vec3 env=mat3(INV_VIEW_MATRIX)*ray;
	float sheen=1.-smoothstep(.016,.18,abs(env.x*.42+env.y*.82+.2*env.z-.34));
	float glaze=.033+.5*pow(clamp(1.-dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO=print_col*.69;
	ROUGHNESS=.27+deckle*.17;
	SPECULAR=.31;
	CLEARCOAT=.36;
	CLEARCOAT_ROUGHNESS=.31;
	float type_band=1.-smoothstep(.83,.934,UV.y);
	ALBEDO*=.6+.4*type_band;
	EMISSION=print_col*(.51+.28*pool)*(.62+.38*type_band)+
		vec3(.64,.85,1.)*glaze*(.13+.61*sheen+smoothstep(.17,.87,env.y)*.5);
}