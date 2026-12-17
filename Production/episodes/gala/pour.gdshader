shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float tick;
uniform float veil;
uniform float seed0;
uniform vec4 cloud:source_color;
float grit(vec2 p){
	vec3 l=fract(p.xyx*vec3(.1031,.11369,.13787));
	l+=dot(l,l.yzx+31.32);
	return fract((l.x+l.y)*l.z);
}
float turbulence(vec2 p){
	vec2 a=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(grit(a),grit(a+vec2(1,0)),f.x),mix(grit(a+vec2(0,1)),grit(a+1.),f.x),f.y);
}
void vertex(){
	vec3 centre=(VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
	VERTEX=centre+VERTEX*length(MODEL_MATRIX[0].xyz);
	POSITION=PROJECTION_MATRIX*vec4(VERTEX,1.);
}
void fragment(){
	vec2 p=UV-.5;
	vec2 w=p+vec2(seed0,tick*.121);
	float mist=turbulence(w*5.)*.596+turbulence(w*13.+tick*.32)*.316+turbulence(w*31.)*.088;
	ALBEDO=cloud.rgb*(.44+mist*.69);
	ALPHA=veil*(1.-smoothstep(.046,.499,length(p)+.287*(.58-mist)))*smoothstep(.32,.709,mist)*.612;
}
