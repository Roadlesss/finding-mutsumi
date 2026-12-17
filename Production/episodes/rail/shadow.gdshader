shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,fog_disabled;
void fragment(){
	vec2 spot=(UV-.5)*2.;
	float d=dot(spot,spot);
	ALBEDO=vec3(.002,.001,.007);
	ALPHA=(1.-smoothstep(.0,.97,d))*(.411+.273*exp(-d*7.));
}

