shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 world;
varying vec4 paint;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	paint=COLOR;
}
float wavelet(vec2 q){return fract(sin(dot(floor(q),vec2(31.8933,16.951)))*49313.76);}
void fragment(){
	vec3 base=paint.rgb;
	vec2 ice=world.xz*vec2(.583,2.29);
	float a=wavelet(ice);
	float d=length(fract(ice)-.5);
	float haze=smoothstep(25.,88.,distance(world,CAMERA_POSITION_WORLD));
	float shine=(1.-smoothstep(.0,.128,d))*smoothstep(.863,.99,a)*(.22+.48*pow(.5+.5*cos(a*61.+TIME*2.56),2.1));
	float pool=.91+.084*smoothstep(.13,.26,sin(world.z*.173+world.x*.145));
	ALBEDO=mix(base*pool+vec3(shine),vec3(.046,.112,.291),haze*.739);
}
