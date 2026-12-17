shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform float drift=0.;
void fragment(){
	float f=1.-UV.y;
	float u=UV.x-.5+.051*sin(TIME*4.1+f*10.+drift);
	float smoke=.45+.38*sin(f*18.-TIME*6.1+drift+.33*cos(u*11.));
	float soft=1.-smoothstep(.0,.121+.34*f,abs(u));
	ALBEDO=vec3(.86,.75,.61);
	ALPHA=.53*smoke*soft*smoothstep(.0,.212,f)*(1.-smoothstep(.2,.997,f));
}
