shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float clock=0.;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 view=normalize(world-CAMERA_POSITION_WORLD);
	float halo=smoothstep(-.6,.69,view.y);
	float k=(view.x+.28*view.y)*51.;
	float shine=.62+.21*sin(k+clock*.191)+.183*cos(k*2.42-clock*.142);
	vec3 ink=mix(vec3(.003,.023,.098),vec3(.002,.368,.436),halo);
	ALBEDO=ink+vec3(.025,.11,.149)*shine*halo;
}
