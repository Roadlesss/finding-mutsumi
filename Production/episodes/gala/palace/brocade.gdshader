shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D sheet_tone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D inlay:hint_default_white,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 color:source_color;
uniform int kind;
varying vec3 pt;
varying vec3 axis;
float petal(vec2 p,vec2 at,vec2 size){
	vec2 q=(p-at)/size;
	return 1.-smoothstep(.82,1.078,length(q));
}
void vertex(){
	if(kind==1){
		pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		axis=abs(MODEL_NORMAL_MATRIX*NORMAL);
	}else{
		pt=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
		axis=abs(NORMAL);
	}
}
uniform float candle=0.;
// Long tapered incisions live on the object. Fade them before their
// period falls below three pixels, even on a foreshortened lapel.
float cut_line(float along,float across){
	float phase=across+.112*sin(along*.431)+.065*sin(along*.867);
	float footprint=fwidth(phase);
	float keep=1.-smoothstep(.149,.343,footprint);
	float tip=smoothstep(-.136,.76,sin(along*.481+sin(across*.93))+.451*sin(across*1.333));
	float width0=.037+.106*tip;
	float gap=abs(fract(phase)-.5);
	return tip*keep*(1.-smoothstep(width0-.5*footprint,width0+.5*footprint+.007,gap));
}
instance uniform float worn_lip=0.;
void fragment(){
	vec3 a=axis.x>max(axis.y,axis.z)?vec3(.0,.0,1.):vec3(1.,.0,.0);
	vec3 b=axis.y>max(axis.z,axis.x)?vec3(.0,.0,1.):vec3(.0,1.,.0);
	vec2 p=vec2(dot(pt,a),dot(pt,b));
	vec2 uv=p*(kind==1?.781:(kind==2?2.694:1.649));
	if(kind==3)uv*=1.97;
	vec2 wave=texture(sheet_normal,uv).rg*2.-1.;
	float wear=texture(sheet_rough,uv).r;
	vec3 fibers=texture(sheet_tone,uv).rgb;
	float fleck=dot(fibers,vec3(.286,.561,.153));
	float shimmer=0.;
	float rough=kind==3?.237:.737;
	float metal=kind==3?.773:.0;
	vec3 dye=color.rgb;
	float cistern=(kind==3||kind==4)?texture(inlay,uv).r:.918;
	float edge=smoothstep(.013,.421,length(fwidth(NORMAL)));
	float carat=texture(sheet_rough,uv*vec2(1.991,.639)+.37).r;
	float abrasion=edge*(.071+.38*smoothstep(.467,.789,carat));
	if(kind==1){
		vec2 f=p*vec2(1.649,1.231);
		f.x+=mod(floor(f.y),2.)*.5;
		vec2 g=fract(f)-.5;
		g.x=abs(g.x);
		float stem=1.-smoothstep(.006,.014+fwidth(g.x),abs(g.x-.139-.071*sin(g.y*11.72)));
		float leaf=petal(g,vec2(.217,.133),vec2(.066,.169));
		float drop=petal(g,vec2(.0,.127),vec2(.084,.236));
		float heart=petal(g,vec2(.164,-.198),vec2(.078,.128));
		float filigree=abs(g.x+abs(g.y)*.636-.411);
		float trim=1.-smoothstep(.003,.009+fwidth(g.x),filigree);
		float rim=max(trim,max(stem*.763,max(leaf,max(drop,heart))))*(1.-smoothstep(.371,.481,abs(g.y)));
		dye=mix(dye*.53,vec3(.281,.183,.082),rim*(.221+.197*fleck));
		rough=mix(.818,.579,rim);
		metal=rim*.189;
		shimmer=rim*.002;
	}else if(kind==2){
		dye*=clamp(.67+2.195*fleck,.661,1.606);
		shimmer=.114*pow(1.-max(.0,abs(dot(VIEW,NORMAL))),2.);
		rough=.758;
	}else if(kind==3){
		float line=texture(sheet_rough,uv*vec2(.69,4.17)).r;
		dye*=.889+fleck*.168+.121*line;
		vec3 gild=mix(vec3(.835,.398,.155),vec3(.937,.837,.634),carat);
		dye=mix(dye,gild,abrasion*.389);
		rough=.229+.125*abrasion+.12*(line-.571);
		metal=.842-.162*abrasion;
		shimmer=.017;
	}else if(kind==5){
		dye*=.913+.18*fleck;
		rough=.215+.16*abrasion;
	}else if(kind==6){
		dye*=.83+.23*fleck;
		rough=.437;
	}else if(kind==4){
		dye*=.928+.071*sin(179.*p.y+4.31*sin(p.x*2.431)+fleck*13.);
		rough=.282;
	}else{
		dye*=.773+.413*fleck;
		shimmer=.056*metal;
	}
	vec3 relief=a*wave.x+b*wave.y;
	if(kind!=1)relief=mat3(normalize(MODEL_MATRIX[0].xyz),normalize(MODEL_MATRIX[1].xyz),normalize(MODEL_MATRIX[2].xyz))*relief;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*relief*(kind==3?.109:(kind==5?.064:.331)))*(FRONT_FACING?1.:-1.);
	if(kind==2||kind==1){
		vec3 world=pt*(kind==2?87.:18.);
		float along=dot(world,vec3(.926,-.456,.57));
		float across=dot(world,vec3(.254,.936,.387));
		float line=cut_line(along,across);
		float tone=clamp(.692-.476*abs(dot(NORMAL,VIEW))+.23*wear,.0,.80);
		float incision=line*tone;
		dye*=1.-.724*incision;
		shimmer*=1.-.851*incision;
		rough=min(.97,rough+.264*incision);
	}
	ALBEDO=dye;
	AO=clamp(.56+.46*cistern-.133*edge-.112*(1.-wear),.636,1.);
	AO_LIGHT_AFFECT=.33;
	// Bartop: hand-worn satin along the front lip instead of a mirror bevel.
	float lip=worn_lip*smoothstep(.866,.929,pt.y);
	CLEARCOAT=(1.-lip)*(kind==4?.462:(kind==3?.29:(kind==5?.276:.0)));
	CLEARCOAT_ROUGHNESS=kind==4?.187:.253;
	METALLIC=metal;
	ROUGHNESS=mix(clamp(rough+(wear-.53)*.31,.145,.984),.634+.161*wear,lip);
	SPECULAR=(kind==3?.72:.316)*(1.-.41*lip);
	EMISSION=dye*(shimmer+candle);
	RIM=kind==2?.141:.0;
	RIM_TINT=.712;
}
