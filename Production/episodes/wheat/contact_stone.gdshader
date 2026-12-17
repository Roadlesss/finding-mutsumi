shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
uniform vec2 half_base;
uniform float radius;
void fragment() {
	vec2 p=(UV-vec2(.5))*(half_base*2.+vec2(.096));
	vec2 d=abs(p)-half_base+vec2(radius);
	float sd=min(max(d.x,d.y),0.)+length(max(d,vec2(.0)))-radius;
	float distance=max(sd,0.);
	ALBEDO=vec3(.058,.035,.023);
	ALPHA=.50*exp(-distance*217.)+.22*exp(-distance*69.)+.14*exp(-distance*42.)*(1.-smoothstep(.0,.045,distance));
}
