shader_type spatial;
render_mode unshaded,cull_disabled,depth_test_disabled,depth_draw_never,fog_disabled,shadows_disabled;

uniform sampler2D stage_depth:hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D stage_normal:hint_normal_roughness_texture,filter_nearest,repeat_disable;

void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}

// Reconstruct positive view distance from reverse-Z. The span only ever
// crosses a single neighbour; no scene colour is filtered by this pass.
vec4 read_plate(vec2 at,vec2 clip){
	float z=textureLod(stage_depth,at,.0).r;
	vec3 n=textureLod(stage_normal,at,.0).xyz*2.-1.;
	return vec4(n,1./max(.000001,dot(clip,vec2(z,1.))));
}

void fragment(){
	vec2 inv=vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w);
	vec2 pixel=1./VIEWPORT_SIZE;
	vec2 at=SCREEN_UV;
	vec2 x=vec2(pixel.x,0.);
	vec2 y=vec2(0.,pixel.y);
	vec4 centre=read_plate(at,inv);
	vec4 r=read_plate(at+x,inv);
	vec4 l=read_plate(at-x,inv);
	vec4 u=read_plate(at+y,inv);
	vec4 d=read_plate(at-y,inv);
	// Compare opposed gradients instead of raw slope. This keeps the
	// oblique floor clear and draws on the near lip of the silhouettes.
	vec4 a=read_plate(at-x+y,inv);
	vec4 b=read_plate(at+x+y,inv);
	vec4 c=read_plate(at-x-y,inv);
	vec4 e=read_plate(at+x-y,inv);
	// Average the edge strength along its tangent only. Isolated one-
	// pixel cuts receive very little ink, and glass is composited later.
	float distance0=max(centre.w,.18);
	float zoom=VIEWPORT_SIZE.y/distance0;
	float s0=max(r.w+l.w-2.*centre.w,u.w+d.w-2.*centre.w);
	vec4 fall=smoothstep(vec4(2.1),vec4(14.),(vec4(r.w,l.w,u.w,d.w)-centre.w)*zoom);
	vec4 wings=smoothstep(vec4(3.6),vec4(21.),(vec4(a.w,b.w,c.w,e.w)-centre.w)*zoom);
	float cuts=dot(fall,vec4(.185))+dot(wings,vec4(.102));
	float rim=max(dot(r.xyz-l.xyz,r.xyz-l.xyz),dot(u.xyz-d.xyz,u.xyz-d.xyz));
	float wall=dot(a.xyz+b.xyz-c.xyz-e.xyz,a.xyz+b.xyz-c.xyz-e.xyz);
	float base=dot(a.xyz+c.xyz-b.xyz-e.xyz,a.xyz+c.xyz-b.xyz-e.xyz);
	float crease=smoothstep(.25,1.59,.47*rim+.1325*max(base,wall));
	float face=smoothstep(.044,.58,cuts)*smoothstep(1.16,8.6,zoom*s0);
	float mark=max(face,.495*crease*(1.-smoothstep(.001,.033,abs(s0)/distance0)));
	float stroke=smoothstep(.002,.966,mark+.02);
	ALBEDO=vec3(.0024,.0023,.0053);
	ALPHA=mix(mark,stroke,.17)*.868;
}
