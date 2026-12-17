shader_type spatial;
render_mode unshaded;
varying vec3 foil_pos;
void vertex() {foil_pos=VERTEX;}
void fragment(){
	vec2 p=foil_pos.xy;
	vec3 r=reflect(-VIEW,normalize(NORMAL));
	float column=.5+.5*r.x-.35*p.x;
	float coast=.12*sin(column*7.1)+.032*cos(column*15.8);
	float level=.28*r.y+p.y-coast;
	vec3 base=mix(vec3(.055,.175,.31),vec3(.227,.697,.752),smoothstep(-.7,.56,level));
	base+=vec3(.044,.097,.081)*smoothstep(.077,.14,level);
	float band=fract(1.15*column+.42*p.y);
	float flare=smoothstep(.32,.354,band)*(1.-smoothstep(.46,.48,band))+.69*smoothstep(.53,.56,band)*(1.-smoothstep(.589,.617,band));
	base+=vec3(.216,.338,.34)*flare;
	float glare=pow(1.-max(0.,dot(normalize(NORMAL),VIEW)),3.);
	base+=vec3(.247,.24,.19)*glare;
	base*=1.-.19*smoothstep(.56,.614,max(abs(p.x)-.042,abs(p.y)));
	ALBEDO=base;
}
