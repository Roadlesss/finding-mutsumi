// Physical shock front adapted from Godot VFX Library heat_distortion (MIT).
// The refraction is restricted to a moving wavefront in the 3D scene.
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform sampler2D view_feed:hint_screen_texture,repeat_disable,filter_linear;
uniform sampler2D noise_texture:repeat_enable,filter_linear_mipmap;
uniform vec4 tint:source_color;
uniform float age=1.;
uniform float strength=.013;
uniform float radiance=.7;
void fragment(){
	vec2 coord=(UV-.5)*2.;
	float r=length(coord);
	float spread=.096+.773*(1.-pow(1.-clamp(age,.0,1.),1.74));
	vec2 noise_uv=UV*1.81+vec2(age*.61,-age*.219);
	vec2 distortion=texture(noise_texture,noise_uv).rg-.5;
	float wobble=.052*distortion.x;
	float edge=r-spread+wobble;
	float mask=1.-smoothstep(.034,.231,abs(edge));
	float flare=exp(-abs(edge)*76.);
	float chin=exp(-abs(edge+.083)*62.);
	float cut=smoothstep(.09,.317,r)*(1.-smoothstep(.79,.985,r));
	float ease=cut*(1.-smoothstep(.28,.98,age));
	vec2 direction=coord/max(.012,r);
	float compression=cos(edge*34.)*mask;
	vec2 delta=(direction*compression+distortion*.552)*strength*ease;
	vec3 orange=texture(view_feed,SCREEN_UV+delta*1.47).rgb;
	vec3 green=texture(view_feed,SCREEN_UV+delta).rgb;
	vec3 blue=texture(view_feed,SCREEN_UV+delta*.46).rgb;
	vec3 light=vec3(orange.r,green.g,blue.b);
	float threads=pow(max(.0,cos(48.*atan(coord.y,coord.x)+2.741*distortion.r)),9.);
	ALBEDO=light+tint.rgb*(flare+.391*chin+.283*threads*mask)*radiance;
	ALPHA=ease*min(1.,.044+mask+flare);
}
