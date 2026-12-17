shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength=.5;
void fragment(){
	float d=length(2.*UV-1.);
	ALBEDO=vec3(.012,.008,.024);
	ALPHA=(1.-smoothstep(.04,1.,d))*strength;
}
