shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D fibre : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D copy : source_color, repeat_disable, filter_linear;
uniform float lift = 0.0;
uniform float swing = 0.0;
uniform float column = 0.0;
uniform float cover = 0.0;
uniform vec3 paper : source_color = vec3(0.98,0.95,0.89);

void vertex() {
	float x = UV.x-.5;
	float y = UV.y-.5;
	float bend = .010*(x*x+.08)+lift*(.055*x*x+.015*sin(4.7*x+3.4*y+swing)*(.69+y));
	VERTEX.z += bend;
	float slope = (.020*x+lift*(.110*x+.0705*cos(4.7*x+3.4*y+swing)*(.69+y)))/.224;
	NORMAL = normalize(vec3(-slope,-.12*lift,1.));
}
void fragment() {
	float pulp=texture(fibre,UV*.87).r;
	float edge=smoothstep(0.0,.015,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	vec3 base=paper*(.73+.37*pulp)*mix(.78,1.,edge);
	vec3 press=texture(copy,vec2((UV.x+column)/3.,UV.y)).rgb;
	if(FRONT_FACING) base*=mix(vec3(1.),press,cover);
	else base*=mix(vec3(1.),mix(vec3(1.),press,.054),cover);
	ALBEDO=base;
	ROUGHNESS=.837+.102*pulp;
	SPECULAR=.19;
	AO=.82+.18*edge;
}

