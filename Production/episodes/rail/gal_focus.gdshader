shader_type canvas_item;
render_mode unshaded;
uniform sampler2D passenger_view : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float attention : hint_range(0.0,1.0) = 0.0;
uniform bool skylight = false;
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 p=(uv-.5)*vec2(1.62,1.0);
	float fringe=smoothstep(.08,.72,length(p));
	float weight=skylight? .36:1.;
	vec3 night=textureLod(passenger_view,uv,attention*weight*(2.20+fringe)).rgb;
	float v=pow(uv.y,4.0)+.75*fringe;
	vec3 grade=night*vec3(.90,.777,.76)+vec3(.017,.003,.016);
	night=mix(night,grade,clamp(.42+.56*v,.0,1.));
	night*=1.0-min(.79,.05+.64*v);
	COLOR=vec4(night,attention);
}