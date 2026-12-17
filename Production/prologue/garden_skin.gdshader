shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform bool water=false;
uniform sampler2D ripple : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tooth : filter_linear_mipmap, repeat_enable;
varying vec3 local_p;
void vertex(){
	local_p=VERTEX;
}
void fragment(){
	vec2 coord=vec2(local_p.x+local_p.z*.62,local_p.y*.59)*8.27;
	vec3 grain=texture(ripple,coord).xyz*2.-1.;
	float pores=texture(tooth,coord).r;
	if(water){
		float rim=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),2.5);
		vec3 deep=vec3(.045,.147,.072);
		float light=pow(max(0.,dot(NORMAL,normalize(vec3(-.39,.56,.71)))),21.);
		ALBEDO=mix(deep,vec3(.45,.79,.83),rim*.68+light*.3);
		EMISSION=light*vec3(.343,.386,.383)+rim*vec3(.021,.049,.043);
		SPECULAR=.109;
		ROUGHNESS=.32;
		CLEARCOAT=.0;
		METALLIC=.041;
	}else{
		float bottom=smoothstep(.125,.162,local_p.y);
		vec3 g=vec3(grain.x,grain.y,.0)*.158;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*g);
		ALBEDO=COLOR.rgb*(.761+.415*pores)*(.67+.38*bottom);
		ROUGHNESS=.248+pores*.231;
		AO=.55+bottom*.43;
		SPECULAR=.416;
		CLEARCOAT=.0;
		EMISSION=ALBEDO*.17;
	}
}

