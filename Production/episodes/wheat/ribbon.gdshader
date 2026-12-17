shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform sampler2D stamp : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color;
uniform float strength=.0;
uniform float seed=.0;
void fragment(){
	vec2 q=UV;
	float t=fract(TIME*1.29+seed*9.736);
	float glow=smoothstep(.0,.13,t)*(1.-smoothstep(.71,1.,t));
	float uv=pow(max(.0,1.-abs(q.x-.5)*2.),1.719);
	float ripple=pow(max(.0,1.-abs(q.y-(.27+.61*t))*2.21),2.);
	vec4 trace=texture(stamp,vec2(q.x,q.y));
	ALBEDO=tint.rgb*2.43;
	ALPHA=strength*glow*(uv*ripple*.442+trace.a*.377)*smoothstep(.0,.2,q.y)*(1.-smoothstep(.872,1.,q.y));
}
