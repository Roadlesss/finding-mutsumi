shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,shadows_disabled;
uniform vec4 ink:source_color=vec4(.98,.8,.53,.15);
uniform float offset=0.;
uniform bool spark=false;
void fragment(){
	vec2 d=UV*2.-1.;
	float m=max(.0,1.-length(d));
	if(spark){
		float p=pow(m,3.)+.51*pow(max(.0,1.-abs(d.x*d.y)*62.),2.)*m*m;
		ALBEDO=ink.rgb;ALPHA=ink.a*clamp(p,.0,1.);
	}else{
		float b=1.24+sin(d.x*12.+offset+.43*TIME)*.26+cos(d.x*24.+offset-.96*TIME)*.19;
		ALBEDO=ink.rgb;
		ALPHA=ink.a*b*pow(m,1.36);
	}
}
