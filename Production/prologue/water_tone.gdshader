shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float elapsed=1.;
void fragment(){
	float t=elapsed/.713;
	vec2 p=UV*2.-1.;
	float d=length(p);
	float wave=abs(fract(1.96*d-2.51*t+.54)-.5);
	float ripples=1.-smoothstep(.011,.083,wave);
	float pass=1.-smoothstep(.25,.67,abs(d+0.37-1.9*t));
	float fleck=.54+.41*sin(12.*atan(p.x,p.y)+1.6*t);
	ALBEDO=mix(vec3(.34,.888,1.),vec3(1.36,1.07,.64),fleck);
	ALPHA=ripples*pass*fleck*(1.-smoothstep(.75,1.,d))*(1.-smoothstep(.52,1.,t));
}
