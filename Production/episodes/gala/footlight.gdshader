shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	vec2 p = UV*2.0-1.0;
	ALBEDO = vec3(.016, .008, .021);
	ALPHA = .68*(1.-smoothstep(.16,.97,length(p)));
}
