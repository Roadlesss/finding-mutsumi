shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float shade = (1.0 - smoothstep(.13, 1.0, dot(p,p)));
	ALBEDO = vec3(.007, .009, .027);
	ALPHA = shade * shade * .38;
}
