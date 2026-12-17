shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D sheet_tone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float span=2.;
uniform float luma=.35;
uniform float emboss=.5;
uniform float roughness=.49;
uniform vec4 wash:source_color;
uniform int kind=0;
varying vec3 pt;
varying vec3 axis;
float hash(vec2 z){
	vec3 p=fract(z.xyx*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float patches(vec2 uv){
	vec2 p=floor(uv);
	vec2 f=fract(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(p),hash(p+vec2(1,0)),f.x),mix(hash(p+vec2(0,1)),hash(p+1.),f.x),f.y);
}
void vertex(){
	pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 ts=axis.x>axis.y&&axis.x>axis.z?vec3(0.,.0,1.):vec3(1.,.0,.0);
	vec3 bin=axis.y>max(axis.x,axis.z)?vec3(.0,.0,1.):vec3(.0,1.,.0);
	vec2 p=vec2(dot(ts,pt),dot(bin,pt));
	vec2 q=p/span;
	if(kind==1)q=q.yx;
	vec3 raw=texture(sheet_tone,q).rgb;
	float r=texture(sheet_rough,q).r;
	vec2 relief=texture(sheet_normal,q).rg*2.-1.;
	if(kind==1)relief=relief.yx;
	float brightness=dot(raw,vec3(.242,.641,.117))/luma;
	float scale=clamp(brightness,.253,1.827);
	float soft=patches(p*.927)+.157*patches(p*3.47);
	float response=clamp(roughness+(r-.546)*.44,.17,.927);
	vec3 pigment=wash.rgb*mix(1.,scale,.779);
	if(kind==0){
		float chip=clamp((brightness-.943)*.791,-.56,.584);
		pigment=wash.rgb*(1.+chip);
		pigment+=.096*(raw-vec3(raw.g));
		pigment=mix(pigment,vec3(.288,.279,.244),.19*(1.-smoothstep(.026,.087,brightness)));
		response*=.951;
	}
	if(kind==1){
		pigment=wash.rgb*mix(.619,1.241,clamp(brightness*.516,.0,1.));
		pigment*=.972+.063*soft;
	}
	if(kind==2){
		pigment=mix(pigment,wash.rgb,.327);
		pigment*=.94+.113*soft;
	}
	if(kind==3 || kind==5){
		float stain=patches(p*vec2(1.18,.89)+vec2(.02,.29))+.232*patches(p*5.44)+.084*patches(p*19.);
		float oxidised=smoothstep(.614,.821,stain);
		float damp=smoothstep(.593,.713,stain);
		vec3 tint=kind==3?vec3(.178,.113,.066):vec3(.064,.074,.066);
		vec3 fleck=mix(wash.rgb*clamp(brightness,.113,1.984),tint*scale,oxidised*.49);
		if(kind==3){
			float stripe=patches(p*vec2(8.113,.352)+soft*.249);
			fleck*=mix(.518,1.,smoothstep(.161,.67,stripe));
			fleck=mix(fleck,raw*vec3(.481,.519,.434),.293);
		}
		pigment=fleck*(1.-damp*.331);
		response=mix(response,kind==3?.247:.096,damp);
	}
	if(kind==4){
		float chalk=patches(p*vec2(1.316,7.423))*.89+.11*hash(floor(p*257.));
		float wiped=smoothstep(.397,.826,chalk)*.13;
		pigment=mix(wash.rgb*(.78+.19*scale),vec3(.377,.466,.421),wiped);
		pigment*=.746+.43*soft;
		response+=.05*soft;
	}
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(ts*relief.x+bin*relief.y)*emboss)*(FRONT_FACING?1.:-1.);
	// Use the same chips as the albedo and bump map. Darken recessed grout,
	// never the entire school. Keep the day palette intact at a distance.
	float seams=(1.-smoothstep(.14,.86,scale))*(kind==0||kind==5?.67:.26);
	float pores=clamp(seams+length(relief)*.22,0.,.78);
	AO=1.-pores*.57;
	AO_LIGHT_AFFECT=.21;
	ALBEDO=pigment*(1.-pores*.116);
	ROUGHNESS=clamp(response+pores*.12,.067,.95);
	SPECULAR=kind==5?.647:.334;
}
