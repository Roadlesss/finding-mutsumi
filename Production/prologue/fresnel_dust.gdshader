shader_type spatial;
render_mode unshaded, cull_back, blend_add, depth_draw_never, fog_disabled, shadows_disabled;

// A short shaft inside the glazed booth. The front pane cuts it off, so it
// never leaks across the console. The actual light acts on the actor and set.
uniform float open_gate : hint_range(0.0, 1.0) = 0.0;
varying float z_in_set;
void vertex() {
	z_in_set = (MODEL_MATRIX * vec4(VERTEX, 1.)).z;
}
void fragment() {
	float incident = clamp(dot(NORMAL, VIEW), 0., 1.);
	float feather = smoothstep(0., .78, incident);
	float gate = smoothstep(.0, .079, UV.y) * (1.-smoothstep(.19,.985, UV.y));
	float glass = 1.-smoothstep(-13.91,-13.793, z_in_set);
	ALBEDO = vec3(1.,.739,.458);
	ALPHA = .125 * gate * feather * glass * open_gate;
}
