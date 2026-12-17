shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never,shadows_disabled;
uniform float weight=.67;
void fragment(){
	float m=max(.0,1.-length(UV*2.-1.));
	ALBEDO=vec3(.036,.009,.005);ALPHA=weight*pow(m,1.58);
}
