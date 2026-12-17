shader_type spatial;
stencil_mode write, compare_always, 7;
render_mode unshaded, cull_disabled;
uniform vec4 base:source_color=vec4(1.);
uniform sampler2D weft:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D thread_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float weft_scale=0.;
uniform float weft_luma=.5;
uniform float strength=1.;
uniform int part=0;
uniform bool portrait=false;
void fragment(){
	vec3 N=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	vec3 V=normalize(VIEW);
	vec3 L=normalize(vec3(-.49,.87,.19));
	vec3 H=normalize(V+L);
	float ndl=dot(N,L);
	float ndv=max(dot(N,V),0.);
	float ndh=max(dot(N,H),0.);
	float wrap=.61*smoothstep(-.72,.91,ndl)+.39*smoothstep(.138,.243,ndl);
	if(portrait){
		wrap=.68*smoothstep(-.59,.86,ndl)+.32*smoothstep(.06,.41,ndl);
		wrap*=.77+.23*smoothstep(.1,.86,ndv);
	}
	float thin=1.-smoothstep(.07,.35,ndv);
	float tint=clamp(dot(N,vec3(-.37,.19,.185))+.42,.0,1.);
	vec3 albedo=base.rgb;
	vec3 bloom=vec3(0.);
	if(part==1){
		albedo=COLOR.rgb*mix(vec3(.71,.371,.487),vec3(1.17,.959,.863),wrap);
		albedo+=vec3(.047,.013,.007)*tint;
		bloom=vec3(1.,.67,.58)*(.041*pow(ndh,18.)+.096*thin*tint);
		albedo*=1.-.14*thin;
		albedo*=mix(vec3(.57,.37,.42),vec3(1.),smoothstep(.015,.086,ndv));
		albedo*=mix(vec3(.88,.731,.75),vec3(1.),smoothstep(.0,.18,ndv));
		if(portrait){
			float edge=pow(1.-ndv,2.);
			albedo*=mix(vec3(.73,.61,.53),vec3(1.04,1.01,1.),smoothstep(-.44,.84,dot(N,normalize(vec3(-.134,.54,.83)))));
			bloom+=vec3(.12,.088,.079)*pow(ndh,28.);
			bloom+=vec3(.067,.052,.03)*edge*smoothstep(.13,.7,N.x);
		}
	}else if(part==2){
		albedo=COLOR.rgb*mix(vec3(.61,.34,.50),vec3(1.08,.96,1.05),wrap);
		float glint=pow(ndh,76.)+.53*pow(max(0.,dot(N,normalize(V+vec3(.37,.21,.08)))),106.);
		bloom=vec3(.98,.81,.72)*(.04+glint+.19*thin);
		if(portrait){
			vec3 s=normalize(vec3(-.36,.41,.84)+V);
			float window=pow(max(.0,dot(s,N)),133.)*.69;
			bloom+=vec3(.78,.85,1.)*window;
		}
	}else if(part==3){
		albedo*=mix(vec3(.38,.31,.36),vec3(.97,.93,.89),wrap);
		bloom=vec3(1.,.65,.26)*(.38*thin+pow(ndh,21.)+.52*smoothstep(.45,.68,abs(N.y)));
	}else{
		vec2 st=UV/max(.001,weft_scale);
		vec3 fiber=texture(weft,st).rgb;
		vec2 twist=texture(thread_normal,st).rg-.5;
		float dye=dot(fiber,vec3(.27,.60,.13))/weft_luma;
		albedo*=clamp(1.+.74*(dye-1.)+dot(twist,vec2(.39,-.5)),.76,1.27);
		albedo*=mix(vec3(.46,.376,.47),vec3(.99,.929,.894),wrap);
		bloom=vec3(1.,.78,.44)*.150*thin*tint;
	}
	ALBEDO=(albedo+bloom)*strength*.71;
}

