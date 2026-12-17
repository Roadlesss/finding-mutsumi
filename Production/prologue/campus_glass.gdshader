shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float night=.0;
uniform bool outside=false;
varying vec3 address;
float key(vec2 x){
	vec3 q=fract(x.xyx*vec3(.124,.113,.109));
	q+=dot(q,q.zyx+29.691);
	return fract((q.x+q.z)*q.y);
}
float mist(vec2 x){
	vec2 i=floor(x);
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(x));
	return mix(mix(key(i),key(i+vec2(1.,.0)),f.x),mix(key(i+vec2(.0,1.)),key(i+vec2(1.)),f.x),f.y);
}
void vertex(){address=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 ray=normalize((INV_VIEW_MATRIX*vec4(-VIEW,0.)).xyz);
	vec2 p=vec2(address.z*.8+address.x*.532,address.y);
	vec2 q=p+vec2(ray.x+ray.z,ray.y)*2.9;
	float cloud=mist(q*.213+vec2(TIME*.043,8.94))+.314*mist(q*.64-vec2(TIME*.017,.0));
	float stratus=smoothstep(.435,.973,cloud);
	float altitude=smoothstep(-.29,.63,ray.y);
	vec3 sky=mix(vec3(.504,.798,.868),vec3(.176,.493,.831),altitude);
	sky=mix(sky,vec3(.988,.925,.866),stratus*.89);
	float branch=.28*mist(q*vec2(.7,.93))+.48*mist(q*.914)+.28*mist(q*3.95);
	float blossom=smoothstep(.524,.679,branch-ray.y*.87);
	sky=mix(sky,mix(vec3(.762,.366,.367),vec3(1.,.793,.751),smoothstep(.378,.74,branch)),blossom*.87);
	float bar=abs(fract((q.x+.84*ray.x)*.349)-.5);
	float pane=smoothstep(.032,.065,bar);
	vec3 room=mix(vec3(.061,.153,.172),vec3(.174,.386,.433),pane);
	float curtain=1.-smoothstep(.017,.245,min(UV.x,1.-UV.x)+.039*sin(q.y+5.3*UV.x));
	room+=vec3(.34,.198,.156)*curtain*(.812+.169*sin(103.*UV.x+sin(q.y)));
	float glint=pow(abs(dot(normalize(ray),normalize(vec3(.615,.697,.53)))),15.);
	float gleam=smoothstep(.886,.963,fract(q.x*.12+q.y*.275));
	vec3 daylight=outside?mix(room,sky,.364+.129*gleam):mix(room,sky,.844-.198*curtain);
	daylight+=vec3(1.,.834,.621)*(.396*glint+.088*gleam);
	vec2 streak=vec2(p.x*44.,p.y*1.734+TIME*.64);
	float rain=smoothstep(.673,.884,mist(streak))*mist(streak*.53);
	vec3 cold=mix(vec3(.003,.013,.015),vec3(.032,.128,.136),stratus*(.33+.46*pane));
	cold+=vec3(.014,.047,.041)*rain;
	float rim=smoothstep(.0,.062,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	vec3 glass=mix(daylight,cold,night)*(.667+.333*rim);
	ALBEDO=glass*(outside?.55:.24);
	EMISSION=glass*(outside?.358:.797);
	SPECULAR=.56;
	ROUGHNESS=mix(.319,.156,night);
}
