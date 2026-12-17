shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform sampler2D slide:source_color,filter_linear_mipmap,repeat_disable;
uniform float alpha=.5;
uniform float pulse=.0;
varying vec3 q;
void vertex(){q=VERTEX;}
void fragment(){
	vec2 uv=vec2(q.x*.405+.5,.5+q.z*.13);
	vec3 pic=texture(slide,clamp(uv,.0,1.)).rgb;
	float y=dot(pic,vec3(.24,.68,.08));
	float line=step(.939,abs(uv.x*2.-1.))+.5*step(.97,abs(uv.y*2.-1.));
	float sweep=exp(-87.*abs(uv.y-fract(-TIME*.26)));
	vec3 tint=mix(vec3(.101,.049,.067)+vec3(y*.546),vec3(1.35,.214,.131),clamp(line,.0,1.));
	ALBEDO=tint+vec3(.235,.063,.048)*sweep;
	ALPHA=alpha*clamp(.56+y*.296+line*.55+sweep*.134,.0,1.);
}
