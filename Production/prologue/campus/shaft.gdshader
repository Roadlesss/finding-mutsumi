shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,fog_disabled;
uniform sampler2D dust:repeat_enable,filter_linear_mipmap;
void fragment(){
	vec2 p=UV;
	float fall=p.y;
	float ray=(p.x-.266-.341*fall)/(.207+.542*fall);
	float mist=exp(-ray*ray*19.);
	float ed=1.-smoothstep(.014,.54,abs(ray));
	float normal=textureLod(dust,vec2(ray*.76,p.y*.114-TIME*.017),2.).r;
	float wave=textureLod(dust,vec2(ray*3.,p.y*.58+TIME*.027),2.).g;
	float width=.31+.29*sin(ray*33.04)+.156*sin(ray*48.59-1.);
	float shade=ed*(.8*(.227+.37*width)+.733*mist)*(.515+normal*.63+wave*.394);
	ALBEDO=mix(vec3(.281,.51,.91),vec3(.62,.819,1.),normal*normal*.49)*shade;
	ALPHA=.379*pow(max(.0,1.-fall),.556)*smoothstep(.0,.177,fall);
}