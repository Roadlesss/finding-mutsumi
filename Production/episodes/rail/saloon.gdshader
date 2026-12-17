shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wear:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fur:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D brush:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D foil:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 pigment:source_color;
uniform vec2 span=vec2(1.);
uniform int finish=0;
varying vec3 place;
varying vec3 facing;
float hash(float x){return fract(sin(x*524.224)*12545.891);}
void vertex(){
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 n=abs(facing);
	vec2 uv=place.xy;
	vec3 tangent=vec3(1,0,0);
	vec3 bitangent=vec3(0,1,0);
	if(n.y>n.x && n.y>n.z){
		uv=place.xz;
		bitangent=vec3(0,0,1);
	}else if(n.x>n.z){
		uv=place.zy;
		tangent=vec3(0,0,1);
	}
	float seam=0.;
	float timber=1.;
	vec2 aspect=vec2(1.);
	if(finish==3){
		// Staggered 28 cm black-walnut boards, grain running along the car.
		float run=(place.x+3.086)*3.57143;
		float lane=floor(run);
		float joint=(place.z+hash(lane+88.05)*2.781)/2.78;
		float offset=floor(joint)+lane*37.1;
		float tone=hash(offset*.946);
		timber=.871+.239*tone;
		uv=place.zx+vec2(hash(offset*2.86),hash(offset*1.91))*.724;
		tangent=vec3(0,0,1);
		bitangent=vec3(1,0,0);
		vec2 gap=abs(fract(vec2(joint,run))-.5);
		vec2 bevel=vec2(.002,.011)+fwidth(vec2(joint,run))*.412;
		vec2 edge=smoothstep(vec2(.5)-bevel,vec2(.5),gap);
		seam=max(edge.x,edge.y);
	}
	uv/=span;
	vec3 tone=texture(grain,uv).rgb;
	vec2 weave=texture(relief,uv).xy-.5;
	float abrasion=texture(wear,uv).r;
	float luma=dot(tone,vec3(.27,.60,.13));
	float stroke=finish==0?1.956:(finish==3?1.847:(finish==2?1.43:.931));
	vec3 front=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	vec3 fibre=mat3(VIEW_MATRIX)*tangent;
	vec3 warp=mat3(VIEW_MATRIX)*bitangent;
	vec3 dx=dFdx(VERTEX);
	vec3 dy=dFdy(VERTEX);
	float curve=(dot(dFdx(front),dx)+dot(dFdy(front),dy))/max(.00003,length(dx)+length(dy));
	float recess=smoothstep(.004,.119,-curve);
	float lip=smoothstep(.007,.244,curve)*(1.-smoothstep(.398,.884,abrasion));
	float dust=smoothstep(.328,.823,abrasion)*min(1.,length(weave)*2.14);
	AO=clamp(1.-.319*recess-.176*dust-.536*seam,.276,1.);
	AO_LIGHT_AFFECT=.596;
	NORMAL=normalize(front+(fibre*weave.x+warp*weave.y)*stroke);
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.42);
	if(finish==0){
		float knots=clamp(1.+(luma-.619)*4.21,.317,1.884);
		ALBEDO=(1.+.194*lip)*pigment.rgb*knots*mix(vec3(1.),tone*vec3(1.37,1.66,2.01),.37);
		ROUGHNESS=clamp(.328+(abrasion-.702)*1.12,.223,.61);
		SPECULAR=.431;
		CLEARCOAT=.319;
		CLEARCOAT_ROUGHNESS=.281;
	}else if(finish==3){
		vec3 oil=pow(max(tone,vec3(.001)),vec3(2.37))*vec3(.431,.294,.263);
		float streak=clamp(1.+(luma-.589)*3.512,.462,1.664);
		ALBEDO=oil*streak*timber*(1.-.827*seam);
		ROUGHNESS=clamp(.27+(abrasion-.573)*.72+seam*.361,.194,.68);
		SPECULAR=.413;
		CLEARCOAT=.517*(1.-seam);
		CLEARCOAT_ROUGHNESS=.261;
	}else if(finish==2){
		float patina=smoothstep(.32,.671,luma)*(1.-smoothstep(.316,.59,abrasion));
		ALBEDO=mix(pigment.rgb*vec3(.49,.314,.26),pigment.rgb*vec3(1.327,1.164,.986),patina);
		ALBEDO*=mix(vec3(1.),tone*vec3(1.856,2.081,2.518),.41);
		ROUGHNESS=clamp(abrasion*.829,.142,.571);
		ALBEDO+=lip*vec3(.068,.049,.026);
		METALLIC=.743*texture(foil,uv).r;
		SPECULAR=.752;
		EMISSION=ALBEDO*(.083+.187*edge+.115*smoothstep(.53,.91,NORMAL.y));
	}else{
		float nap=texture(fur,uv).r;
		float flow=texture(brush,uv).r*6.283185;
		vec3 grain_axis=normalize(fibre*cos(flow)+warp*sin(flow));
		float tangent_view=clamp(dot(grain_axis,VIEW),-1.,1.);
		float flash=pow(max(.0,1.-tangent_view*tangent_view),6.)*nap;
		float pile=clamp((luma-.291)*4.31+1.,.521,1.741);
		if(finish==4){
			// Floral jacquard. Preserve the scanned dark floral shapes and fibre height.
			float flower=clamp((luma-.248)*3.72+.811,.362,1.819);
			ALBEDO=pigment.rgb*flower*(.841+flash*.41);
			ALBEDO+=vec3(.082,.008,.011)*smoothstep(.18,.442,luma);
		}else if(finish==5){
			ALBEDO=vec3(.187,.0031,.0143)*clamp(1.+(tone.r-.574)*5.71,.648,1.384);
			ALBEDO*=.691+.519*flash+.526*edge;
		}else{
			ALBEDO=pigment.rgb*pile*(.617+.496*edge+.784*flash)*vec3(.77,.856,1.074);
		}
		// The GLB uses metric projection. Build its tangent frame explicitly
		// so the two measured axes survive both furniture and mirrored drapes.
		TANGENT=normalize(fibre-dot(fibre,NORMAL)*NORMAL);
		BINORMAL=normalize(cross(NORMAL,TANGENT));
		ANISOTROPY=clamp(nap*.922,.0,.887);
		ANISOTROPY_FLOW=vec2(cos(flow),sin(flow));
		ROUGHNESS=clamp(abrasion+(finish==1?-.112:.089),.439,.959);
		SPECULAR=finish==1?.37:.255;
		RIM=.272+.133*nap;
		RIM_TINT=.71;
		EMISSION=ALBEDO*.137*edge;
	}
}
