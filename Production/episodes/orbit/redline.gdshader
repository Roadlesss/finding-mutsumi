shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;
uniform float elapsed=0.;
void fragment() {
	float t=UV.x;
	float y=UV.y*2.-1.;
	float ray=(sin(83.*t-elapsed*17.)*.049+.033*sin(152.*t+elapsed*26.)+.012*sin(273.*t-elapsed*35.))*sin(t*3.14159);
	float reach=1.-smoothstep(.49,1.,elapsed);
	float trace=smoothstep(.524,.631,t+elapsed*.972-.401);
	float pulse=1.-smoothstep(.0,.251,abs(t-.989+elapsed*1.51));
	vec3 hot=vec3(1.,.048,.026);
	vec3 cold=vec3(.088,.671,1.);
	vec3 thread=mix(hot,cold,trace);
	float core=exp(-abs(y)*23.);
	float fringe=exp(-abs(y)*4.)*.616;
	float spark=exp(-abs(y-ray*4.)*67.)*pulse;
	float twist=exp(-abs(y-(.29+.091*sin(13.*t))*sin(t*25.-elapsed*41.))*83.)*pulse;
	float end=min(1.,min(t,1.-t)*54.);
	EMISSION=thread*(core*1.387+fringe*1.66+trace*.17+spark*1.34+twist*.911)+vec3(1.)*(core*1.721+pulse*.214+spark);
	ALPHA=clamp(end*(core*2.4+fringe+twist+spark+pulse*.19)*reach,0.,1.);
}
