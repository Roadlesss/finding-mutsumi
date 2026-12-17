shader_type spatial;
render_mode cull_disabled, unshaded;
uniform float phase = 0.0;
void vertex() {
	float w = sin(VERTEX.z * 1.18 + TIME * 1.43 + phase) + 0.42 * sin(TIME*3.0+VERTEX.y*2.);
	VERTEX.z += w*.025*UV.y;
	VERTEX.x -= sign(VERTEX.x)*w*.016*UV.y;
}
void fragment() {
	float crease=1.-smoothstep(.003,.017,abs(UV.x));
	vec3 tint = COLOR.rgb * (.73+.27*smoothstep(-.3,.31, UV.x));
	ALBEDO = tint + vec3(.067,.093,.021) * crease * (1.-UV.y);
}
