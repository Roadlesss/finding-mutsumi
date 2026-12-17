shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D stock:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bumps:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D worn:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pits:hint_default_white,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 stain:source_color=vec4(1.);
uniform int mode=0;
uniform float emboss=.0;
varying vec3 p;
varying vec3 face;
void vertex(){
	if(mode>=3){
		p=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
		face=abs(NORMAL);
	}else{
		p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		face=abs(MODEL_NORMAL_MATRIX*NORMAL);
	}
}
void fragment(){
	vec2 uv=face.x>max(face.y,face.z)?p.zy:(face.y>face.z?p.xz:p.xy);
	uv*=mode==0?.462:(mode==1?.334:(mode==2?1.917:.836));
	if(mode>=4)uv*=3.371;
	vec3 c=texture(stock,uv).rgb;
	float grit=dot(c,vec3(.36,.5,.14));
	float q=texture(worn,uv).r;
	vec2 b=texture(bumps,uv).rg*2.-1.;
	float damp=smoothstep(.032,.071,grit)*(1.-smoothstep(.13,.34,grit));
	float hue=mode==1?.37:(mode==2?.78:.46);
	vec3 salt=stain.rgb*(.61+min(1.41,grit*3.36));
	if(mode==0){
		salt=stain.rgb*(.09+min(1.17,grit*1.96));
		salt*=mix(.86,1.12,smoothstep(.03,.41,grit));
	}
	if(mode==3)salt=stain.rgb*(.68+min(.65,grit*2.33));
	ALBEDO=mix(salt,salt*mix(vec3(.56,.49,.53),vec3(1.09),q),.43);
	ROUGHNESS=clamp(q*hue+.075-.073*damp,.099,.819);
	METALLIC=mode==3?.69:(mode==0?.235:.029);
	SPECULAR=mode==0?.72:.56;
	float rim=smoothstep(.031,.411,length(fwidth(NORMAL)));
	float deposit=mode>=4?texture(pits,uv).r:mix(.673,1.,smoothstep(.114,.624,grit));
	float wear=rim*(.137+.368*smoothstep(.384,.689,texture(worn,uv*vec2(.816,3.16)+.827).r));
	if(mode>=4){
		vec3 body=stain.rgb*(.901+.227*grit);
		body=mix(body,vec3(.672,.592,.533),wear*(mode==4?.377:.127));
		ALBEDO=body;
		METALLIC=mode==4?.814:(mode==5?.217:.0);
		ROUGHNESS=clamp((mode==4?.193:mode==5?.281:.697)+q*.176+wear*.139,.125,.884);
		CLEARCOAT=mode==5?.33:.0;
		CLEARCOAT_ROUGHNESS=.331;
	}
	EMISSION=emboss*mix(ALBEDO,stain.rgb,.587);
	AO=clamp(.521+.539*deposit-.143*rim,.559,1.);
	AO_LIGHT_AFFECT=.409;
	vec3 dx=dFdx(VERTEX);
	vec3 dy=dFdy(VERTEX);
	vec2 ua=dFdx(uv),ub=dFdy(uv);
	vec3 tangent=dx*ub.y-dy*ua.y;
	vec3 across=dy*ua.x-dx*ub.x;
	float rev=sign(ua.x*ub.y-ub.x*ua.y);
	tangent*=inversesqrt(max(1.e-15,dot(tangent,tangent)))*rev;
	across*=inversesqrt(max(1.e-15,dot(across,across)))*rev;
	NORMAL=normalize(NORMAL+(tangent*b.x+across*b.y)*(mode>=4?.126:(mode==2?.16:.298)));
}
