shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform sampler2D background:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform float progress=0.;
uniform float amp=1.;
uniform float warp=1.;
uniform float beat=0.;
float sinewave(float u,float k){
	float m=(sin(u*36.+k*3.21)+sin(u*72.16+k*2.12)*.51+sin(u*116.1-k*1.781)*.327+sin(u*197.231+k*2.217)*.18);
	return m;
}
float linear_ray(vec2 p,float reach){
	return exp(-abs(p.y)*143./max(.13,1.-abs(p.x)*.331))*(1.-smoothstep(.057,reach,abs(p.x)));
}
void fragment(){
	vec2 p=(UV*2.-1.)*vec2(1.,-1.);
	float fade=1.-smoothstep(.27,1.,progress);
	float flare=1.-smoothstep(.02,.66,progress);
	float flash=flare*amp;
	float r=length(p);
	float angle=atan(p.y,p.x+.00001);
	float fan=smoothstep(.08,.37,p.x+.423*r);
	float edge=.42+.35*smoothstep(0.,.64,progress)-.054*p.y+.04*amp;
	float line=abs(edge-r);
	float pane=(.236+.101*cos(angle*9.)+.34*smoothstep(edge*.511,edge,r))*fan*(1.-smoothstep(edge-.031,edge+.01,r))*smoothstep(.081,.316,r);
	float rim=(.7*exp(-line*134.)+.27*exp(-line*27.))*fan;
	float bevel=exp(-abs(edge*.942-r)*201.)*fan*.44;
	vec2 normal=p/max(.005,r);
	float split=(.0014*pane+.0041*rim+.0016*bevel)*warp*fade;
	vec2 uv=SCREEN_UV+normal*split;
	vec3 window=vec3(textureLod(background,uv-normal*split*.59,.0).r,textureLod(background,uv,.0).g,textureLod(background,uv+normal*split*.67,.0).b);
	float bolt=0.;
	for(int j=0;j<3;j++){
		float k=float(j);
		float theta=(k-1.)*.58+.134*sin(k+beat*2.);
		vec2 s=mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)))*p;
		float jag=sinewave(s.x,beat+k*2.731);
		float wave=jag*.032*smoothstep(.02,.24,s.x);
		float trunk=abs(s.y+wave);
		bolt+=(exp(-trunk*258.)+.26*exp(-trunk*92.))*smoothstep(.015,.094,s.x)*(1.-smoothstep(.454,.821,s.x));
	}
	float rays=linear_ray(p,.467+.497*flash)+linear_ray(p.yx,.338+.438*flash);
	float aura=exp(-r*10.93);
	float core=exp(-r*30.46);
	float white=(1.-smoothstep(.031,.127,r))*amp*(1.-smoothstep(.36,.94,progress));
	float streak=.6*exp(-abs(p.x)*93.)*(1.-smoothstep(.373,.961,abs(p.y)));
	vec3 tint=vec3(.109,.681,1.);
	vec3 ice=vec3(.751,.962,1.);
	float wash=(.144+.196*flash);
	ALBEDO=mix(window,tint,.28*pane+.06*rim);
	EMISSION=(tint*(pane*.42+rim*1.66+streak+bolt*.9*amp+aura*1.514)+ice*(bevel*2.57+flash*(2.16*bolt+7.63*rays)+core*(2.2+4.9*amp)))*fade;
	EMISSION+=vec3(.799,.977,1.)*white*6.63;
	ALPHA=clamp(white+(aura*.721+core+pane+rim+bevel+streak+.9*amp*bolt+rays*(.774+wash))*fade,0.,1.);
}
