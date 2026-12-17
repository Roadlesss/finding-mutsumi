shader_type spatial;
render_mode blend_mix,unshaded,depth_draw_never;
void fragment() {
	float edge=pow(clamp(1.-dot(NORMAL,VIEW),.0,1.),2.5);
	vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float glow=exp(-abs(r.y-r.x*.41-.283)*23.);
	float strip=exp(-abs(r.y-r.x*.41-.229)*57.);
	float pane=exp(-abs(r.x+.415)*13.);
	ALBEDO=mix(vec3(.382,.641,.96),vec3(1.,.793,.508),glow+strip*.4);
	ALPHA=.007+.168*edge+.072*glow+.029*strip+.043*pane;
}

