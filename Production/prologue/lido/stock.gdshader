shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D neg:hint_screen_texture, repeat_disable,filter_linear_mipmap;
uniform sampler2D cast_matte:hint_default_black,filter_linear,repeat_disable;
uniform float interior=0.;
uniform float frame_no=0.;
uniform float amount=1.;
float random(vec3 p){
	p=fract(p*vec3(.1031,.0973,.1099));
	p+=dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}
vec3 high(vec2 p,float mip){
	vec3 rgb=textureLod(neg,p,mip).rgb;
	return rgb*smoothstep(.642,.98,dot(rgb,vec3(.41,.46,.13)));
}
void fragment(){
	vec2 p=SCREEN_UV;
	vec2 q=(p-.5)*2.;
	float corners=dot(q,q)*.5;
	vec2 coord=p-q*(corners*.0051)*amount;
	float actor=textureLod(cast_matte,coord,0.).r;
	vec3 base=textureLod(neg,coord,0.).rgb;
	float luma=dot(base,vec3(.213,.715,.072));
	float tone=smoothstep(.14,.68,luma);
	vec3 scatter=high(coord,2.5)*.61+high(coord,4.24)*.42;
	vec3 toe=mix(vec3(.018,.028,.043),vec3(.006,.014,.027),interior);
	vec3 silver=mix(vec3(.973,1.,1.028),vec3(.913,.974,1.064),interior);
	vec3 stock=mix(silver,vec3(1.068,1.,.948),tone);
	vec3 c=clamp((base-.29)*mix(1.048,1.104,interior)+.29,0.,1.);
	c=c*stock+toe*(1.-tone);
	c=mix(c,base,.4*actor);
	c+=scatter*vec3(.32,.121,.046)*mix(.76,1.21,interior)*(1.-luma*.69);
	c*=1.-smoothstep(.18,1.09,corners)*(.179+.121*interior)*(1.-actor*.54);
	float grain=(random(vec3(FRAGCOORD.xy,frame_no))+random(vec3(FRAGCOORD.yx,frame_no+9.5))-1.)*(.012+.019*sin(luma*3.14));
	c+=grain*(1.-actor*.65);
	COLOR=vec4(mix(base,c,amount),1.);
}