shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D field : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 size_m=vec2(.075,.126);
uniform float voltage=1.;
uniform float charge=1.;
uniform float interference=0.;
uniform float scan=0.;
uniform float reduced=0.;
varying vec2 slot;
void vertex(){
	slot=vec2(VERTEX.x,-VERTEX.y)/size_m+.5;
}
float grain(vec2 x){
	return fract(52.9821*fract(dot(x, vec2(.06711,.00584))));
}
float edge(vec2 p,vec2 h,float w){
	vec2 delta=abs(p)-h;
	return smoothstep(-w,w,-max(delta.x,delta.y));
}
void fragment(){
	vec2 v=slot-.5;
	float drop=grain(vec2(floor(slot.y*177.),floor(scan*22.)))-.5;
	float lum=grain(floor(slot*vec2(186.,392.))+floor(scan*19.)*.7);
	vec2 scene=.5+v*vec2(.363,.818);
	scene.x+=drop*.017*interference*(1.-reduced);
	vec3 view=textureLod(field,scene,1.1).rgb;
	float y=dot(view,vec3(.23,.71,.06));
	float ir=.015+pow(max(.0,y),.657)*1.98;
	vec3 p=vec3(.199,.461,.43)*ir;
	p+=vec3(.52,.93,.87)*(lum-.5)*(.042+.092*interference);
	p*=1.-smoothstep(.19,.561,dot(v,v))*.76;
	p+=.006*sin(1255.*slot.y);
	vec2 a=abs(v)-vec2(.328,.231);
	float crop=max(edge(a+vec2(.049,0.),vec2(.048,.002),.003),edge(a+vec2(0.,.027),vec2(.004,.026),.003));
	float reticle=max(edge(v,vec2(.041,.0016),.002),edge(v,vec2(.002,.022),.002));
	vec2 b=slot-vec2(.449,.904);
	float battery=edge(b,vec2(.352,.013),.003);
	float cap=edge(b-vec2(0.,.052),vec2(.352,.012),.003);
	float gaps=step(.121,fract((b.x+.35)*11.426));
	vec3 silver=vec3(.317,.657,.606);
	p=mix(p,silver,(crop+.792*reticle)*.827);
	p=mix(p,silver,gaps*battery*mix(.157,.774,step(b.x,.7*voltage-.35)));
	p=mix(p,mix(vec3(.701,.298,.128),silver,step(.988,charge)),cap*mix(.186,.851,step(b.x,.7*charge-.35)));
	vec2 recording=(slot-vec2(.149,.105))*vec2(1.,1.66);
	p+=vec3(.78,.035,.024)*(1.-smoothstep(.017,.025,length(recording)))*(.816+.171*cos(4.66*scan));
	p=mix(p,vec3(.072,.102,.098),.034);
	ALBEDO=max(vec3(.0),p);
	ALPHA=1.;
}