shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled,depth_test_disabled,fog_disabled;
uniform sampler2D veil:source_color,filter_linear_mipmap,repeat_disable;
uniform vec2 follow=vec2(.0);
uniform float drift=0.;
uniform float density=1.;
void fragment(){
	vec2 uv=UV;
	vec2 drift_uv=vec2(.019*sin(follow.x*.132+.15*sign(uv.x-.5)),.067*sin(follow.y*.113)+.012*sin(drift*.116));
	vec2 p=.5+(uv-.5)*vec2(.964,.936)+drift_uv;
	vec2 q=.5+(uv-.5)*vec2(.851,.911)+drift_uv*2.39;
	vec4 a=textureLod(veil,p,1.731);
	vec4 b=textureLod(veil,q,2.263);
	vec3 ink=vec3(.00153,.0024,.0054);
	vec3 color=mix(ink*1.77+b.rgb,.66*ink+a.rgb*.869,a.a);
	ALBEDO=color;
	ALPHA=max(a.a,b.a*.216)*density;
}
