shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint:source_color=vec4(.98,.67,.28,1.);
uniform float opacity=.16;
uniform float hour=0.;
uniform float envelope=0.;
varying float height;
varying float angle;
void vertex(){
	height=clamp(.5-VERTEX.y,0.,1.);
	angle=atan(VERTEX.z,VERTEX.x+.000001);
}
void fragment(){
	float roll=angle*.27+hour*.063;
	float shaft=clamp(dot(normalize(VIEW),normalize(NORMAL)),.0,1.);
	float falloff=pow(max(.0,shaft),1.12)*smoothstep(.0,.12,height)*(1.-smoothstep(.52,1.,height));
	float smoke=.674+.076*sin(roll*17.+.364*sin(height*6.27))+.041*cos(91.*roll-.834*hour+height*.951);
	float carbon=.5+.5*cos(hour*.526+7.*height-5.*roll);
	float flakes=step(.99863,cos(roll*173.+height*63.+hour*1.441)*sin(389.*height-1.02*hour));
	ALBEDO=tint.rgb*(smoke+.18*carbon+.61*flakes);
	ALPHA=clamp(opacity*(falloff+envelope*.57*smoothstep(.21,.49,height)*(1.-smoothstep(.59,.96,height))),.0,.7);
}
