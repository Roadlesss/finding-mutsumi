shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_disabled;
uniform bool meadow=false;
uniform sampler2D fibre : source_color,repeat_enable,filter_linear_mipmap;
varying vec3 place;
varying float gust;
varying float layer;
varying float seed;
void vertex(){
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	layer=meadow?.05:clamp(VERTEX.y*1.08,0.,1.);
	vec2 p=meadow?place.xz:MODEL_MATRIX[3].xz;
	seed=meadow?.0:fract(34.*sin(dot(p,vec2(31.723,17.721))));
	gust=.47*sin(dot(p,vec2(.907,.361))-TIME*.793)+.28*cos(p.y*.806+TIME)+.24*sin(dot(p,vec2(2.44,-.394))-TIME*2.03);
	if(!meadow){
		vec3 wind=vec3(.055+gust*.121+.028*cos(seed*6.28+TIME*2.),0.,-.042);
		VERTEX+=transpose(MODEL_NORMAL_MATRIX)*wind*layer*layer;
	}
}
void fragment(){
	float sun=.52+.47*sin(place.x*.708+place.z*.412-TIME*.428+gust*.3);
	vec3 tone=texture(fibre,place.xz*.35+place.y*.21).rgb;
	float d=dot(tone,vec3(.25,.65,.1));
	float wheat=smoothstep(.11,.97,layer+gust*.26);
	float fleck=.5+.5*sin(layer*83.+seed*6.28);
	vec3 ivory=mix(vec3(.83,.386,.042),vec3(.96,.585,.149),wheat);
	vec3 dry=mix(vec3(.49,.167,.032),vec3(.95,.603,.094),sun)*(.832+d*.524);
	vec3 straw=meadow?dry:mix(dry*.81,ivory*(.879+fleck*.17+seed*.134),wheat);
	ALBEDO=straw*(.776+sun*.243);
	EMISSION=straw*mix(.088,.493,wheat)*(.744+sun*.343);
	ROUGHNESS=.878;
	NORMAL=FRONT_FACING?NORMAL:-NORMAL;
}
