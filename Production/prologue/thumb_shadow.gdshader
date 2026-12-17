shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
uniform float pressure=.0;
void fragment(){
	// Soft occlusion on the phone glass in millimetres. The moving tip
	// compresses the near shadow and the hard side rail stops the wrist.
	vec2 p=vec2((UV.x-.5)*76.,(.5-UV.y)*126.+8.);
	vec2 a=vec2(34.,12.)+pressure*vec2(-3.44,-4.76);
	vec2 b=vec2(48.,-14.);
	vec2 leg=b-a;
	float t=clamp(dot(p-a,leg)/dot(leg,leg),0.,1.);
	float near=length(p-a-leg*t);
	float tip=1.-smoothstep(5.6,12.9-.9*pressure,near);
	float edge=smoothstep(30.,38.,p.x)*(1.-smoothstep(7.,48.,abs(p.y+37.)));
	ALBEDO=vec3(.017,.006,.018);
	ALPHA=clamp(tip*(.34+.14*pressure)*(1.-.61*t)+.26*edge,.0,.51);
}
