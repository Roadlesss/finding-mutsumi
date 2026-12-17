shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;
uniform sampler2D scratches : filter_linear_mipmap, repeat_enable;
uniform sampler2D bump : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec2 span = vec2(1.,1.);
uniform float clear = .0;
void fragment(){
	vec2 metre=UV*span;
	float fog=texture(scratches,metre*.73).r;
	vec2 scratch=texture(bump,metre*.71).xy*2.-1.;
	vec2 fine=(metre+vec2(.014,.023))*52.86;
	vec2 d=abs(fract(vec2(fine.x+fine.y,fine.x-fine.y))-.5);
	vec2 wire=1.-smoothstep(vec2(.014),.014+max(fwidth(fine),vec2(.006)),d);
	float fret=max(wire.x,wire.y)*(1.-clear);
	vec3 line=vec3(.02,.032,.027);
	float edge=smoothstep(.51,1.,1.-abs(dot(NORMAL,VIEW)));
	float smear=smoothstep(.44,.88,fog);
	float flute=.025*sin(metre.x*453.1);
	vec3 blue=vec3(.086,.212,.205)*(.68+.35*fog)+vec3(.045,.13,.109)*edge;
	ALBEDO=mix(blue,line,fret);
	ROUGHNESS=.145+smear*.28;
	SPECULAR=.64;
	METALLIC=.09;
	ALPHA=clamp(.235+.2*smear+.17*edge+.45*fret-.12*clear,.1,.89);
	NORMAL_MAP=vec3(.5+scratch.x*.119+flute,.5+scratch.y*.071,1.);
}