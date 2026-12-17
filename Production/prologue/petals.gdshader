shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 petals;
uniform float drift=1.;
uniform vec3 route=vec3(.0);
uniform float rise=0.;
uniform float gust=-1.;
void vertex(){
	vec3 pos=MODEL_MATRIX[3].xyz;
	float a=INSTANCE_CUSTOM.x*6.2832;
	float t=TIME*drift;
	float age=mod(INSTANCE_CUSTOM.y*8.+t,8.);
	vec3 travel=vec3(.84*age+sin(a+t*1.75)*.23-.42,+.772*age+sin(a+t*2.19)*.21,1.44*age+cos(a+.66*t)*.62);
	if(rise>.0){
		float turn=1.34*a+.83*t;
		float f=fract(INSTANCE_CUSTOM.y+t*(2.86+INSTANCE_CUSTOM.x*1.13)/length(route));
		if(gust>=.0){
			f=clamp((gust-INSTANCE_CUSTOM.y*.348)/.652,.0,1.);
			turn=1.34*a+gust*2.31;
		}
		float arc=sin(3.1415926*f);
		vec3 side=normalize(vec3(route.z,.0,-route.x));
		travel=route*f+side*(.473*sin(6.283*f)+.416*cos(turn)+.241*sin(turn*1.42));
		travel.y+=rise*arc+.113*cos(turn*2.27)+.31*sin(turn)*arc;
		if(gust>=.0)travel.y+=.824*sin(a*3.7+f*2.3)*arc;
		age=f*8.;
	}
	mat3 roll=mat3(vec3(cos(a+t*2.7),sin(a+t*2.7),0.),vec3(-sin(a+t*2.7),cos(a+t*2.7),0.),vec3(.0,.0,1.));
	VERTEX.y*=.6+.46*sin(5.1*t+a);
	VERTEX=INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y;
	VERTEX=roll*VERTEX*(.5+INSTANCE_CUSTOM.z)*smoothstep(0.,.52,age)*(1.-smoothstep(7.1,8.,age))+travel;
	petals=mix(vec3(1.28,.198,.356),vec3(1.77,.893,1.16),INSTANCE_CUSTOM.z);
	if(rise>.0) petals=mix(vec3(.979,.093,.196),vec3(1.228,.689,.721),INSTANCE_CUSTOM.x);
}
void fragment(){
	vec2 p=UV-.5;p.y+=abs(p.x)*.13;
	if(length(p*vec2(1.15,.98))>.458 || (p.y>.30+abs(p.x)*1.43))discard;
	ALBEDO=petals*(.86+.31*UV.y);
}