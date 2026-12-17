shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_add,fog_disabled;
uniform float depth_offset=0.;
uniform float width=1.;
uniform float sheet=1.;
uniform float motion=1.;
float grain(vec2 v){
	vec3 p=fract(v.xyx*vec3(.1327,.1683,.145));
	p+=dot(p,p.zxy+17.482);
	return fract((p.x+p.y)*p.z);
}
float streak(vec2 v,float speed,float density,float aspect){
	float lane=floor(v.x);
	float speed0=speed*(.843+.36*grain(vec2(lane,.991+depth_offset)));
	vec2 cell=vec2(lane,floor(v.y-speed0*TIME*motion));
	float wet=grain(cell);
	vec2 p=fract(vec2(v.x,v.y-speed0*TIME*motion));
	float x=abs(p.x-.5-(grain(cell+.37)-.5)*.777);
	float line=1.-smoothstep(.0,.043*width+fwidth(v.x)*.54,x);
	float stem=smoothstep(.061,.078,p.y)*(1.-smoothstep(.098,aspect,p.y));
	return smoothstep(1.-density,1.,wet)*line*stem;
}
void fragment(){
	vec2 st=vec2(UV.x+UV.y*.094,UV.y);
	float long_rain=streak(st*vec2(143.,25.)+depth_offset,27.34,.473,.742);
	float drizzle=streak(st*vec2(286.,32.)+depth_offset*3.7,23.177,.69,.558);
	float hit=long_rain+.576*drizzle;
	float shaft=1.-smoothstep(.065,.273,abs(UV.x-UV.y*.34-.399));
	ALBEDO=vec3(.319,.591,.844)*(hit*(.36+shaft*1.606)+.034*shaft);
	ALPHA=sheet*clamp(.106+.086*shaft,.0,.843);
}