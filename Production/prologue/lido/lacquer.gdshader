shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform sampler2D map_base:source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_normal:filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_rough:filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_ao:hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 ink:source_color;
uniform vec2 gloss;
uniform int varnish;
uniform float grain_bias;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=VERTEX;
	n=NORMAL;
}
void fragment(){
	// Object space projection retains grain when a whole prop is turned or instanced.
	vec3 facing=normalize(n);
	vec3 w=abs(facing);
	w=w*w*w;
	w*=w;
	w/=max(dot(w,vec3(1.)),.001);
	float tile=varnish==0?1.53:(varnish==1?1.16:.56);
	vec3 v=p/tile+vec3(grain_bias,.378,.216);
	vec2 a=v.zy,b=v.xz,c=v.xy;
	if(varnish==0){a=a.yx;c=c.yx;}
	vec3 base=texture(map_base,a).rgb*w.x+texture(map_base,b).rgb*w.y+texture(map_base,c).rgb*w.z;
	vec3 d0=texture(map_normal,a).xyz*2.-1.;
	vec3 d1=texture(map_normal,b).xyz*2.-1.;
	vec3 d2=texture(map_normal,c).xyz*2.-1.;
	float tooth=texture(map_rough,a).r*w.x+texture(map_rough,b).r*w.y+texture(map_rough,c).r*w.z;
	float value=dot(base,vec3(.2126,.7152,.0722));
	vec3 tint=ink.rgb;
	float weight=.34;
	if(varnish==0){
		d0.xy=d0.yx;
		d2.xy=d2.yx;
		tint*=clamp(.55+value*3.72,.42,1.83);
		tint=mix(tint,base*vec3(.78,.66,.71),.104);
		weight=.58;
		CLEARCOAT=.38;
		CLEARCOAT_ROUGHNESS=.38;
	}else if(varnish==1){
		tint*=clamp(.68+value*3.6,.62,1.52);
		CLEARCOAT=.26;
		CLEARCOAT_ROUGHNESS=.42;
	}else{
		tint*=clamp(.77+.74*value,.59,1.34);
		weight=.11;
	}
	float occlusion=dot(vec3(texture(map_ao,a).r,texture(map_ao,b).r,texture(map_ao,c).r),w);
	float crest=clamp((length(dFdx(facing))+length(dFdy(facing)))*1.864,0.,1.);
	float rubbed=smoothstep(.18,.61,1.-tooth)*crest;
	float wax=texture(map_rough,b*.51+c*.85).r;
	tint=mix(tint,mix(tint*1.37,vec3(.51,.415,.31),.38),rubbed*(varnish==0?.26:.65));
	AO=clamp(pow(occlusion,1.8),.29,1.);
	AO_LIGHT_AFFECT=.26;
	ALBEDO=tint*(.73+.27*AO);
	METALLIC=clamp(gloss.x*(varnish==1?.85:.94),0.,.82);
	ROUGHNESS=clamp(gloss.y+(tooth-.49)*(varnish==0?.478:.51)+(wax-.49)*.094-.099*rubbed,.109,.852);
	SPECULAR=.48;
	vec3 dent=vec3(0.,d0.y,d0.x)*w.x+vec3(d1.x,0.,d1.y)*w.y+vec3(d2.x,d2.y,0.)*w.z;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*dent*weight)*(FRONT_FACING?1.:-1.);
}