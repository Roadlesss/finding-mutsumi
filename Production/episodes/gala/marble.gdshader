shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D sheet_tone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D obsidian_tone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D obsidian_rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D obsidian_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform int finish=0;
uniform vec3 ivory:source_color=vec3(.84,.686,.61);
uniform vec3 grape:source_color=vec3(.205,.102,.165);
uniform vec3 amber:source_color=vec3(.846,.523,.236);
varying vec3 pt;
varying vec3 n;
void vertex(){
	pt=finish==4?VERTEX:(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=abs(finish==4?NORMAL:MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 p=(pt.xz*n.y+pt.xy*n.z+pt.zy*n.x)/max(.0001,n.x+n.y+n.z);
	vec2 uv=p/(finish==1?5.673:3.813);
	if(finish==4)uv=p*.749+vec2(.513,.441);
	vec3 grain=texture(sheet_tone,uv).rgb;
	vec2 relief=texture(sheet_normal,uv).rg*2.-1.;
	float gloss=texture(sheet_rough,uv).r;
	float threads=dot(grain,vec3(.299,.586,.115));
	float sheen=0.;
	vec3 color=ivory;
	if(finish==0){
		vec2 h=mat2(vec2(.7071,.7071),vec2(-.7071,.7071))*p/1.834;
		vec2 f=min(fract(h),1.-fract(h));
		float dark=mod(floor(h.x)+floor(h.y),2.);
		float border=min(f.x,f.y);
		float pin=max(f.x,f.y);
		float line=1.-smoothstep(.005,.008+fwidth(border)*.75,border);
		float cross=1.-smoothstep(.056,.059,pin);
		sheen=max(line,cross);
		color=mix(ivory*grain*1.24,texture(obsidian_tone,uv).rgb*vec3(1.4,1.03,1.5)+grape*.67,dark);
		relief=mix(relief,texture(obsidian_normal,uv).rg*2.-1.,dark);
		gloss=mix(gloss,texture(obsidian_rough,uv).r,dark);
		float medallion=abs(length(vec2(pt.x,pt.z+110.31))-9.761);
		sheen=max(sheen,1.-smoothstep(.021,.038,medallion));
		if(medallion<.037)sheen=1.;
	}else if(finish==1){
		color=mix(vec3(.031,.101,.152),vec3(.136,.428,.518),threads*.72);
		color+=grain*vec3(.183,.162,.14);
	}else if(finish==2){
		color=texture(obsidian_tone,uv).rgb*1.42+grape*.673;
		relief=texture(obsidian_normal,uv).rg*2.-1.;
		gloss=texture(obsidian_rough,uv).r;
	}else{
		color=ivory*grain*1.33;
		if(finish==4){
			vec2 q=pt.xz;
			color=mix(vec3(.696,.611,.455),ivory*grain*1.14,.324);
			float tea=abs(length(q-vec2(.163,.306))-.127);
			float seat=abs(length(q-vec2(-.25,.177))-.16);
			float urn=abs(length(vec2(q.x-.346,abs(q.y-.168)-.093))-.066);
			float darkening=smoothstep(.0,.031,min(tea,min(seat,urn)));
			color*=.64+.36*darkening;
			sheen=1.-smoothstep(.001,.002+fwidth(tea),abs(tea-.0074));
			gloss=clamp(gloss+.112,.197,.74);
		}
	}
	if(finish==2){
		color=color*vec3(.643,.731,.893)+vec3(.018,.026,.033);
	}
	vec3 ax=n.x>max(n.y,n.z)?vec3(0.,0.,1.):vec3(1.,0.,0.);
	vec3 ay=n.y>max(n.x,n.z)?vec3(0.,0.,1.):vec3(0.,1.,0.);
	vec3 bump=ax*relief.x+ay*relief.y;
	if(finish==4)bump=MODEL_NORMAL_MATRIX*bump*.291;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*bump*(finish==1?.146:.514));
	color=mix(color,amber,sheen*.917);
	vec3 ray=reflect(-VIEW,NORMAL);
	vec3 reflection=(INV_VIEW_MATRIX*vec4(ray,0.)).xyz;
	vec3 pts=pt+reflection*(5.482/max(.168,reflection.y));
	vec2 coord=fract((pts.xz+vec2(5.,2.43))/vec2(9.6,14.4))-.5;
	float bokeh=1.-smoothstep(.038,.152,length(coord));
	float glows=1.-smoothstep(.003,.013+length(fwidth(coord)),abs(length(coord)-.098));
	float side=smoothstep(.7,1.,abs(ray.x));
	vec3 gold=vec3(.93,.416,.147)*(.331*bokeh+.218*glows)+vec3(.067,.021,.031)*side;
	ALBEDO=color;
	ROUGHNESS=clamp((finish==1?.053:.076)+.196*gloss-sheen*.072,.073,.331);
	METALLIC=finish==1?.093:.143+.453*sheen;
	SPECULAR=.63;
	EMISSION=gold*n.y*(finish==1?.134:.082)*step(.0,reflection.y)+amber*.059*sheen;
	if(finish==0||finish==2){
		SPECULAR=.241;
		ROUGHNESS=.641+gloss*.278;
		METALLIC=.047+.363*sheen;
		EMISSION=vec3(0.);
		if(finish==0)ALBEDO*=vec3(.535,.605,.711);
	}
}
