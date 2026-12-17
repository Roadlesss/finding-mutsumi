shader_type spatial;
render_mode blend_add, unshaded, fog_disabled, depth_draw_never, cull_disabled;
uniform float open : hint_range(0., 1.) = 0.;

// Same 178-degree travel as the paired leaves. The illuminated opening grows
// at both meeting edges and saturates where the fixed oak stops begin.
void fragment() {
	float turn = 3.10668607 * clamp(open, 0., 1.);
	float gap = clamp(1.377 - 1.370 * cos(turn) - .122 * sin(turn) - .016, 0., 1.323);
	float depth = UV.y;
	float x = abs((UV.x - .5) * 4.15);
	float radius = gap * (1. + .407 * depth);
	float softness = .023 + .197 * depth;
	float penumbra = 1. - smoothstep(radius - softness, radius + softness, x);
	float visibility = smoothstep(.0, .09, gap);
	float falloff = pow(max(0., 1. - depth), 1.81);
	float pulse = .978 + .022 * cos(3.91 * TIME);
	ALBEDO = vec3(.32, .73, .986) * pulse;
	ALPHA = penumbra * visibility * falloff * smoothstep(.0, .82, open) * .76;
}
