shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform float opening = 0.0;
uniform float age = 0.0;
uniform float distance_m = 6.5;
varying vec2 coordinates;

void vertex(){
	coordinates=vec2(VERTEX.x/1.696+.5,.5-VERTEX.z/distance_m);
	VERTEX.y+=.054+.149*sin(PI*coordinates.y);
}
float cell_noise(vec2 v){
	vec3 n=fract(vec3(v.xyx)*vec3(.1031,.0997,.0973));
	n+=dot(n,n.yzx+33.33);
	return fract((n.x+n.y)*n.z);
}
void fragment(){
	vec2 q=coordinates;
	if(q.y>opening)discard;
	float edge=abs(q.x*2.-1.);
	float lead=(1.-smoothstep(.0,.039,opening-q.y))*(1.-step(.999,opening));
	vec2 p=q*vec2(1.,distance_m/1.696);
	float tide=sin(p.y*5.11-age*.76)*.124+cos(p.y*3.74+age*.26)*.06;
	float stream=abs(p.x-.5-tide);
	float flow=1.-smoothstep(.0,.25,stream);
	float glow=.5+.5*sin(p.y*13.+q.x*4.6+age*2.25);
	float trim=smoothstep(.83,.97,edge);
	float thread=1.-smoothstep(.004,.021,abs(edge-.813));
	vec2 cells=(p+vec2(.0,age*.057))*13.;
	vec2 u=fract(cells)-.5;
	float seed=cell_noise(floor(cells));
	float point=smoothstep(.69,.91,seed)*(1.-smoothstep(.0,.063+.146*seed,length(u)));
	float tail=1.-smoothstep(.0,.89,abs(u.x)*2.);
	point+=smoothstep(.83,.992,seed)*tail*tail*(1.-smoothstep(.0,.091,abs(u.y)));
	vec3 coat=mix(vec3(.012,.045,.11),vec3(.011,.348,.55),flow*(.513+.334*glow));
	coat+=vec3(.024,.356,.525)*(trim+.84*thread);
	coat+=vec3(2.13,1.42,.67)*lead;
	coat+=mix(vec3(.42,1.22,1.87),vec3(1.97,1.31,.88),step(.956,seed))*point;
	ALBEDO=coat;
	ALPHA=clamp(.73+.118*flow+.227*trim+point*.44+lead*.61,.0,1.);
}
