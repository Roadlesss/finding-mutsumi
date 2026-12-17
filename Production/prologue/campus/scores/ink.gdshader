shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D score:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D fibers:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D tooth:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool chalk=false;
uniform bool excerpt=false;
uniform bool creased=false;
instance uniform float bounce=0.;
uniform vec2 offset;
uniform float curl;
void vertex(){
	float top=1.-UV.y;
	float lift=pow(UV.y,4.)*pow(UV.x,3.);
	VERTEX.z+=curl*(.51*lift+.12*sin(UV.x*6.27+.741)*UV.y-.14*top*top);
	NORMAL=normalize(vec3(-curl*4.5*UV.x*UV.x*UV.y,curl*7.*lift,1.));
	if(creased){
		float hinge=UV.x-.468-.107*UV.y;
		float crossfold=UV.y-.685+.145*UV.x;
		float bump=exp(-abs(hinge)*16.);
		VERTEX.z+=.0096*bump-.0066*exp(-abs(crossfold)*12.)+.0031*sin(UV.y*16.7+UV.x*17.241);
		NORMAL=normalize(NORMAL+vec3(.437*sign(hinge)*bump,-.242*sign(crossfold)*exp(-abs(crossfold)*12.),.0));
	}
}
void fragment(){
	vec2 sheet=UV;
	if(excerpt)sheet=UV*vec2(.931,.467)+vec2(.034,.297);
	if(chalk)sheet=UV*vec2(.891,.374)+vec2(.054,.217);
	vec2 uv=UV*vec2(.657,1.012)+offset;
	float paper=texture(score,sheet,-.493).r;
	float fleck=texture(fibers,uv).r;
	float wear=texture(rough,uv).r;
	float tint=1.-smoothstep(.017,.165,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	vec3 base=vec3(.921,.817,.683)*(.469+fleck*.161)-vec3(.0,.03,.057)*tint;
	vec3 ink=vec3(.009,.006,.013);
	if(chalk){
		base=vec3(.036,.116,.093)*(.47+fleck*.88);
		ink=vec3(.732,.841,.719)*(.69+wear*.337);
	}
	if(creased){
		float seam=abs(UV.x-.468-.107*UV.y);
		float fold=abs(UV.y-.685+.145*UV.x);
		base*=vec3(1.04,.961,.849)*(.932+.196*exp(-seam*116.)-.117*exp(-fold*52.)-.089*exp(-seam*33.));
		ink=vec3(.011,.016,.022);
	}
	if(!FRONT_FACING)paper=.78+.22*paper;
	ALBEDO=mix(ink,base,pow(clamp(paper,.0,1.),chalk?1.496:3.67));
	EMISSION=ALBEDO*vec3(.72,.914,.81)*bounce;
	NORMAL_MAP=texture(tooth,uv).rgb;
	NORMAL_MAP_DEPTH=chalk?.43:(excerpt?.292:.183);
	if(excerpt){
		float nap=texture(fibers,uv*vec2(2.297,5.111)).r;
		ALBEDO*=1.052+.221*nap-.037*tint;
	}
	AO=clamp(.862+.182*wear-.143*tint,.615,1.);
	AO_LIGHT_AFFECT=.312;
	ROUGHNESS=.68+.291*wear;
	SPECULAR=.162;
}
