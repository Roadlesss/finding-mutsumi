shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, fog_disabled;
uniform sampler2D raster : source_color, filter_nearest, repeat_disable;
uniform float afterglow=0.;
uniform float idle=1.;
void fragment(){
	vec2 q=UV*2.-1.;
	// Rounded mask follows the real monitor's engraved inner edge.
	vec2 g=abs(q)*vec2(1.3333,1.)-vec2(1.184,.838);
	float cap=length(max(g,vec2(0.)))+min(max(g.x,g.y),0.)-.149;
	if(cap>.017)discard;
	vec2 uv=clamp(UV,vec2(.002),vec2(.998));
	vec2 radial=q*.00081*dot(q,q);
	vec3 c=texture(raster,uv).rgb;
	c.r=texture(raster,uv+radial).r;
	c.b=texture(raster,uv-radial).b;
	float scan=mix(.907,1.,smoothstep(.13,.5,fract(uv.y*240.)));
	float rim=1.-smoothstep(-.032,.011,cap);
	float corner=dot(q,q);
	float light=pow(max(0.,1.-length((q-vec2(-.41,-.97))*vec2(.61,1.32))),4.61);
	float stripe=max(0.,1.-abs(q.y+.67+q.x*.424)*4.);
	vec3 pearly=vec3(.61,.792,1.)*(.004+stripe*.008+light*.097);
	float flick=1.+.037*afterglow;
	vec3 sharp=c*scan*(1.11-.082*corner)*flick;
	ALBEDO=sharp*rim+pearly;
	EMISSION=(sharp*.511+pearly*.313)*rim;
}
