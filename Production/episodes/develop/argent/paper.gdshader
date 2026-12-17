shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D frame:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec4 frame_rect=vec4(.0,.0,1.,1.);
uniform float develop:hint_range(0,1)=1.;
uniform float sepia=.0;
uniform float negative=.0;
uniform float falloff=.08;
uniform float curl=.0;
uniform float glow=.113;
uniform float holes=.0;
float grain(vec2 p){return fract(52.982*fract(.06711056*p.x+.00583715*p.y));}
void vertex(){
	VERTEX.z+=curl*(UV.y*UV.y*(.61+.28*sin(TIME*1.3+UV.x*1.91))+.119*cos(12.*UV.x)*UV.y);
}
void fragment(){
	vec2 p=UV;
	float grainy=grain(floor(p*vec2(970.,646.)));
	float mask=smoothstep(.0,.007,min(min(p.x,p.y),min(1.-p.x,1.-p.y)));
	vec3 pic=texture(frame,frame_rect.xy+frame_rect.zw*clamp(p,.0,1.)).rgb;
	float y=dot(pic,vec3(.227,.684,.089));
	float density=pow(max(.0,y),.791);
	vec3 silver=mix(vec3(density),vec3(1.-density)*.7,negative);
	silver=mix(silver,pic,sepia);
	float tide=develop*1.71-.231-p.y+.137*sin(p.x*5.82+p.y*4.57)+.026*sin(p.x*18.)+.089*(grainy-.5);
	vec3 wet=mix(vec3(.811,.813,.787),silver,smoothstep(-.105,.137,tide));
	wet=wet*(1.021-.17*dot(p-.5,p-.5))*(.938+.108*grainy);
	if(holes>.5){
		float k=fract(p.y*18.);
		if((p.x<.092||p.x>.908)&&k<.63&&min(p.x,1.-p.x)>.031)discard;
		if(min(p.x,1.-p.x)<.119)wet=vec3(.009,.007,.009);
	}
	ALBEDO=mix(vec3(.781,.761,.725),wet,mask);
	SPECULAR=.21;
	ROUGHNESS=clamp(.453+falloff*grainy-.054*smoothstep(.004,.075,abs(tide)),.09,.847);
	EMISSION=wet*glow;
}
