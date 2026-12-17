shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never;
varying float swell;
varying vec2 current;
void vertex(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float theta=atan(p.y+.0001,p.x);
	float crown=sin(theta*3.+r*12.+TIME*1.17)+.33*cos(r*31.-TIME*2.+theta*5.);
	float f=smoothstep(.0,.61,r)*(1.-smoothstep(.59,.99,r));
	swell=f*(.042+.025*crown)-.017*(1.-smoothstep(.17,.58,r));
	VERTEX.y+=swell;
	current=p*(.59-1.06*smoothstep(.19,.74,r))-.29*vec2(p.y,-p.x);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float angle=atan(p.y+.0001,p.x);
	float t=floor(TIME*20.)/20.;
	float a=angle*3.+r*12.+t*1.17;
	float foam=sin(a)+.53*cos(29.*r+angle*5.-1.7*t)+.119*cos(46.*r+angle*8.);
	float rim=smoothstep(.91,1.18,foam)*smoothstep(.27,.71,r);
	float bubbles=step(1.296,foam);
	float deep=clamp(r*1.66+swell-.11,.0,1.);
	vec3 water=mix(vec3(.007,.013,.077),vec3(.039,.379,.476),deep*deep);
	water+=vec3(.066,.103,.144)*smoothstep(.51,.861,foam)*deep;
	float edge=1.-smoothstep(.628,.997,r+.048*cos(a*1.63+.4));
	vec3 normal=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(current.x,.0,current.y));
	NORMAL=normal*(FRONT_FACING?1.:-1.);
	ALBEDO=mix(water,vec3(.586,.934,.827),max(rim,.66*bubbles));
	ROUGHNESS=.318;
	SPECULAR=.286;
	ALPHA=edge*(.863+.126*rim);
}
