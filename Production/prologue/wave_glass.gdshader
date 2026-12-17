shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform float open:hint_range(0.,1.)=0.;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float strokes(vec2 d,float low,float high){return 1.-smoothstep(low,high,min(d.x,d.y));}
void fragment(){
	vec2 p=UV*vec2(6.3,3.19);
	vec2 edge=min(UV,1.-UV)*vec2(6.3,3.19);
	vec2 grid=abs(fract((p-vec2(1.534,2.141))*2.+.5)-.5);
	float paper=hash(floor(498.*p));
	float crown=strokes(abs(edge-vec2(.051)),.0011,.0046);
	float gridlines=strokes(grid,.001,.006);
	float m=fract(.079*p.x+.041*p.y-.035*TIME);
	float slant=smoothstep(.418,.532,m)*(1.-smoothstep(.535,.551,m));
	float cue=smoothstep(.21,.95,open);
	vec3 jade=mix(vec3(.022,.201,.26),vec3(.009,.089,.108),cue);
	vec3 wash=jade*(.87+.108*paper)+vec3(.048,.074,.077)*slant;
	vec3 etch=vec3(.502,.856,.741);
	ALBEDO=mix(wash,etch,crown*.59+gridlines*(.031+.082*cue));
	SPECULAR=.49;
	ROUGHNESS=.27+.039*paper;
	EMISSION=ALBEDO*.164+vec3(.016,.026,.034)*slant;
	ALPHA=.627+.196*cue+crown*.094;
}
