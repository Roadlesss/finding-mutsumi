shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A plane through the lamp centre, locked to the beam, turning about
// its long axis to keep the radial falloff soft at every viewing angle.
uniform float distance_m=8.;
uniform float radius=1.;
uniform float source_radius=.25;
uniform float amount=.18;
uniform vec4 gold:source_color=vec4(1.,.72,.343,1.);
uniform sampler2D depth_image:hint_depth_texture,filter_nearest,repeat_disable;
varying float strength;
void vertex(){
	vec3 axis=normalize(MODEL_MATRIX[2].xyz);
	vec3 ray=normalize(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
	vec3 side=cross(axis,ray);
	side=length(side)>.0001?normalize(side):normalize(MODEL_MATRIX[0].xyz);
	vec3 turned=transpose(mat3(MODEL_MATRIX))*side;
	VERTEX=turned*((UV.x*2.-1.)*mix(source_radius,radius,UV.y))+vec3(.0,.0,UV.y*distance_m);
	strength=.65+.35*smoothstep(.0,1.,abs(dot(ray,axis)));
}
float noise1(float x){return fract(sin(x*7.48+1.351)*318.37);}
void fragment(){
	float y=UV.y;
	float x=UV.x*2.-1.;
	float d=texture(depth_image,SCREEN_UV).r;
	vec4 p=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,d,1.);
	float soft=smoothstep(.0,.66,VERTEX.z-p.z/max(.00001,p.w));
	float u=x*20.+.28*cos(TIME*.413+y)+.117*sin(TIME+UV.x*32.);
	float air=mix(noise1(floor(u)),noise1(floor(u)+1.),smoothstep(.0,1.,fract(u)));
	float beam=(.658+.475*air)*exp(-x*x*3.032);
	float fade=smoothstep(.0,.031,y)*(1.-smoothstep(.31,1.,y))*exp(-1.731*y);
	float veil=beam*fade*soft*(1.-smoothstep(.735,1.,abs(x)));
	ALBEDO=gold.rgb*1.16;
	ALPHA=clamp(amount*veil*strength,.0,1.);
}