shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
uniform float tilt=1.;
float ha(vec2 p){return fract(52.9829*fract(dot(p,vec2(.06711056,.00583715))));}
float streak(vec2 q,float speed){
	vec2 uv=q*vec2(1.,.039);
	uv.y-=speed*TIME*(.28+.39*ha(vec2(floor(uv.x),4.)));
	vec2 p=fract(uv);
	vec2 c=floor(uv);
	float h=ha(c);
	float width=1.-smoothstep(.012,.081,abs(p.x-.5+(h-.48)*.64+sin(uv.y*27.+h*31.)*.027));
	return step(.73,h)*width*(.1+.9*smoothstep(.065,.975,p.y))*(1.-smoothstep(.97,.993,p.y));
}
void fragment(){
	vec2 p=UV*vec2(4.804,2.7);
	float trace=streak(p*15.,.326)+streak(p*22.,.213)*.5;
	float glare=.24+.18*sin((p.x+tilt*p.y*.37)*2.1);
	float grime=.15+.17*smoothstep(.79,1.,UV.y);
	float grazing=1.-abs(dot(normalize(VIEW),normalize(NORMAL)));
	ALBEDO=vec3(.004,.017,.023)*(.4+glare)+vec3(.016,.04,.047)*trace;
	ALPHA=clamp(grime+glare*.163+grazing*.25+trace*.41,.025,.795);
}
