shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D a:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D b:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D c:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float polarity=.96;
uniform float rigidity=.019;
uniform float intensity=.18;
uniform float phase=.0;
uniform float rows=1.;
void vertex(){
	VERTEX.xyz+=NORMAL*rigidity*(.45*sin(UV.y*1.06+TIME+phase)+.55*sin(UV.y*1.34-TIME*1.74+phase));
}
void fragment(){
	vec2 uv=UV*vec2(1.,rows);
	float gap=min(uv.x,1.-uv.x);
	float edge=1.-smoothstep(.104,.11,gap);
	float slot=fract(uv.y*4.);
	if(gap>.024&&gap<.071&&slot>.217&&slot<.873)discard;
	vec2 st=vec2((uv.x-.124)/.752,(fract(uv.y)-.051)/.898);
	vec3 color;
	float side=mod(floor(uv.y),3.);
	if(side<.9)color=texture(a,st).rgb;
	else if(side<1.9)color=texture(b,st).rgb;
	else color=texture(c,st).rgb;
	float y=smoothstep(.015,.834,pow(max(.0,dot(color,vec3(.24,.63,.13))),.574));
	float silver=mix(y,1.-y,polarity);
	float valid=step(.0,st.x)*step(st.x,1.)*step(.0,st.y)*step(st.y,1.);
	vec3 im=mix(vec3(.064,.038,.037),vec3(1.,.773,.644),silver)*(.55+.21*(1.-polarity));
	ALBEDO=mix(vec3(.012,.008,.011),im,valid);
	float scratch=step(.992,fract(uv.x*377.+phase))*.022;
	ALBEDO+=vec3(scratch);
	EMISSION=ALBEDO*intensity+vec3(.07,.006,.0)*edge;
	ROUGHNESS=.187+.142*valid;
	METALLIC=.268;
	SPECULAR=.735;
}
