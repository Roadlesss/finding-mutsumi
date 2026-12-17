shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;
uniform sampler2D screen:hint_screen_texture,filter_linear_mipmap;
uniform float phase=.0;
uniform float lake=.0;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 pos=p.xz;
	float fall=fract(TIME*.423+phase);
	vec2 center=fract(pos+.537)-.5;
	if(lake>.5)center=fract(pos*.162+phase)-.5;
	vec2 n=center+vec2(.056,-.078);
	float dist=length(n);
	float ripple=sin((dist-.51*fall)*213.)*exp(-34.*abs(dist-.55*fall))*(1.-fall);
	vec2 r=sin(vec2(pos.x*33.+.72*TIME,pos.y*51.-TIME))*.07+normalize(n+vec2(.00001))*ripple;
	vec3 ray=textureLod(screen,clamp(SCREEN_UV+.017*r,.001,.999),.28).rgb;
	vec3 refl=ray*vec3(.61,.41,.35);
	float edge=pow(1.-abs(dot(VIEW,NORMAL)),3.);
	ALBEDO=vec3(.056,.033,.031)+ray*.17;
	EMISSION=mix(refl,vec3(.21,.088,.061),.18+.34*edge);
	NORMAL=normalize(NORMAL+vec3(r.x,.0,r.y)*.47);
	METALLIC=.44;
	SPECULAR=.261;
	ROUGHNESS=.282;
	ALPHA=.67+edge*.23;
}
