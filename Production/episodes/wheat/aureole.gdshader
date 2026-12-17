shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,blend_add,depth_draw_never,fog_disabled;
uniform float flight=1.;
uniform float seed=0.;
void vertex(){
	VERTEX.xy*=1.106;
}
void fragment(){
	float distance0=abs(COLOR.r-.098);
	float pulse=.729+.241*sin(seed+3.248*TIME);
	float haze=exp(-33.*distance0);
	float edge=exp(-103.*distance0);
	vec3 gold=vec3(1.391,.93,.448),sky=vec3(.436,.942,1.393);
	vec3 hue=mix(gold,sky,.5+.5*sin(seed+11.*UV.x+7.*UV.y));
	ALBEDO=hue;
	ALPHA=(.151*haze+.432*edge)*pulse*flight;
}
