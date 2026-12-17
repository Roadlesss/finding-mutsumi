shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

// The fitted face and fabric are drawn by the normal character materials.
// A thin, view-dependent glint follows their skinned surface without moving it.
uniform float exposure : hint_range(0.0, 1.0) = 0.0;
uniform float age = 0.0;
varying float altitude;

void vertex() {
	altitude = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float edge = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float rim = smoothstep(0.10, 0.96, edge);
	float sheen = 0.53 + 0.47 * cos(5.43 * altitude - age * 3.82);
	// Contain the highlight beneath a white sky. The deep green-blue line
	// just inside the halo preserves the outline during a high jump.
	vec3 lake = mix(vec3(0.008, 0.21, 0.34), vec3(0.045, 0.51, 0.63), sheen);
	float halo = smoothstep(0.76, 0.99, edge);
	ALBEDO = mix(lake, vec3(1.11, 2.47, 1.9), halo);
	ALPHA = exposure * (0.24 + 0.49 * rim + 0.095 * sheen);
}
