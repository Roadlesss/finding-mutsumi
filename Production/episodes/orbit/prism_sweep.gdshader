shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

// u = distance from newest sample, v = distance along the luminous edge.
// Depth testing is intentional: the moving edge can pass behind the actor.
void fragment() {
	float u = clamp(UV.x,0.,1.);
	float v = clamp(UV.y,0.,1.);
	float crest = .854 + .079 * sin(u*2.73) - .21 * pow(u,3.);
	float aa = min(.084,fwidth(v)*.65);
	float lip = 1.-smoothstep(.014,.038+aa,abs(v-crest));
	float taper = sin(3.14159265*clamp(.09+u*.91,0.,1.));
	float width = .053 + .60 * sqrt(max(0.,taper)) * (1.-u*.65);
	float inside = smoothstep(crest-width,crest+.001,v)*(1.-smoothstep(crest-.006,crest+.11+aa,v));
	float haze = pow(max(1.-abs(v-crest)/.245,0.),3.);
	float filament = 1.-smoothstep(.003,.014+aa,abs(v-(crest-.054-width*.416)));
	vec3 tip = vec3(.51,.92,1.0);
	vec3 edge = mix(vec3(.038,.096,.97),vec3(.008,.70,.98),inside);
	vec3 flux = tip * (2.17*lip+.52*haze) + edge*(.60*inside+.20*filament);
	ALBEDO = flux;
	ALPHA = clamp(COLOR.a*(1.-u*u)*smoothstep(.035,.26,v),0.,.94);
}
