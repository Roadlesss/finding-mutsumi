shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never;
void fragment(){
	vec2 p=(UV-.5)*vec2(2.,2.);
	float r=dot(p,p);
	ALBEDO=vec3(.004,.003,.005);
	ALPHA=clamp(.476*exp(-r*4.73)+.318*(1.-smoothstep(.12,.91,r)),.0,.773);
}
