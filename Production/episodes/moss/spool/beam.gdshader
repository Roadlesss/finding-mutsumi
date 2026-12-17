shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,shadows_disabled,fog_disabled;
uniform vec3 gel:source_color=vec3(.92,.36,.64);
uniform float power=.72;
uniform float turn=.0;
void fragment(){
	float y=1.-UV.y;
	float edge=abs(UV.x-.5)*2.;
	float lens=edge/(.036+.955*y);
	float rib=pow(abs(sin(turn+UV.x*46.+y*.2)),7.);
	float glow=pow(max(.0,1.-lens),2.12);
	ALBEDO=gel*(1.+.28*rib);
	ALPHA=power*glow*(1.-smoothstep(.218,1.,y))*smoothstep(.0,.024,y);
}
