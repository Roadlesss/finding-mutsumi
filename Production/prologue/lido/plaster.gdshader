shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform sampler2D map_base : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_ao:hint_default_white,filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 ink : source_color;
uniform int style;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if(style>=2){p=VERTEX;n=normalize(NORMAL);}
}
float strip(float x,float w){
	float edge=clamp(fwidth(x)*.67,.0008,.16);
	return 1.-smoothstep(w-edge,w+edge,abs(x));
}
void fragment(){
	vec3 a=abs(n);
	vec3 side=(a.y>.64 || a.z>.64)?vec3(1.,0.,0.):vec3(0.,0.,-1.);
	vec3 crosswise=cross(n,side);
	vec2 uv=vec2(dot(p,side),dot(p,crosswise));
	float scale=style==0?3.18:(style==1?4.1:(style==2?1.82:.56));
	uv=uv/scale+vec2(.433,.286);
	vec3 tex=texture(map_base,uv).rgb;
	float l=dot(tex,vec3(.25,.62,.13));
	vec3 norm=texture(map_normal,uv).xyz*2.-1.;
	float grit=texture(map_rough,uv).r;
	float emboss=.66;
	if(style==0){
		// Photograph of a hangar. Worn out screed and strips of real overspray at human scale.
		float stains=texture(map_rough,uv*.436).r;
		vec2 q=vec2(abs(p.x),-p.z);
		float lanes=strip(q.x-1.59,.023)*strip(q.y-11.7,5.42);
		float tee=strip(q.x-1.43,.18)*strip(abs(q.y-11.7)-5.42,.024);
		float hatch=strip(q.x-3.163,.086)*strip(q.y-9.57,2.29);
		float threshold=strip(q.y-6.403,.048)*strip(q.x,1.41);
		float scuff=clamp(1.3-abs(l-.24)*1.1-abs(norm.x)*1.6-abs(norm.y)*1.4,.0,1.);
		float paint=clamp(max(max(lanes,tee),max(hatch,threshold))*scuff,0.,1.)*step(.8,n.y);
		float slats=smoothstep(.422,.46,fract((q.x+q.y*.77)*3.86));
		vec3 tape=mix(vec3(.021,.026,.027),vec3(.92,.553,.12),mix(1.,slats,max(hatch,threshold)));
		vec3 mixbase=mix(vec3(l),tex,.17)*vec3(.43,.49,.55)*(.67+.48*stains);
		ALBEDO=mix(mixbase,tape,paint*.82);
		float joints=max(strip(abs(fract((q.y-.32)/4.05)-.5)*4.05,.006),strip(q.x-2.43,.007));
		ALBEDO*=1.-.4*joints;
		ROUGHNESS=clamp(.26+grit*.48+stains*.1-paint*.19,.23,.92);
		SPECULAR=.39;
		emboss=.61;
	}else if(style==1){
		float belt=smoothstep(1.17,1.20,p.y);
		ALBEDO=ink.rgb*mix(.6,1.14,belt)*(.55+l*2.85);
		ROUGHNESS=.54+.41*grit;
		SPECULAR=.27;
	}else if(style==2){
		ALBEDO=mix(ink.rgb*(.73+1.08*l),tex,.16);
		ROUGHNESS=clamp(.224+.29*grit,.23,.52);
		SPECULAR=.46;
		emboss=.48;
	}else{
		ALBEDO=ink.rgb*(.73+1.24*l);
		ROUGHNESS=.66+.28*grit;
		SPECULAR=.24;
		emboss=.39;
	}
	float contact=texture(map_ao,uv).r;
	AO=clamp(pow(contact,1.82),.284,1.);
	AO_LIGHT_AFFECT=.35;
	ALBEDO*=.76+.24*AO;
	vec3 slope=(norm.x*side+norm.y*crosswise)*emboss;
	if(style>=2){slope=mat3(MODEL_MATRIX)*slope;}
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*slope)*(FRONT_FACING?1.:-1.);
}
