shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 hue:source_color;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wave:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wear:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float span=1.;
uniform float luma=.5;
uniform float emboss=.4;
uniform float rough=.54;
uniform float metal=.1;
uniform bool floorboards=false;
varying vec3 p;
varying vec3 axis;
void vertex(){
	p=VERTEX/span;
	axis=abs(NORMAL);
}
void fragment(){
	vec3 w=pow(abs(axis),vec3(6.));
	w/=max(.0001,dot(w,vec3(1.)));
	vec2 u=p.zy;
	vec2 v=p.xz;
	vec2 s=p.xy;
	vec3 raw=texture(grain,u).rgb*w.x+texture(grain,v).rgb*w.y+texture(grain,s).rgb*w.z;
	float brightness=dot(raw,vec3(.27,.60,.13));
	float grain_strength=clamp(1.+(brightness/luma-1.)*1.32,.54,1.65);
	vec3 n1=texture(wave,u).xyz-.5;
	vec3 n2=texture(wave,v).xyz-.5;
	vec3 n3=texture(wave,s).xyz-.5;
	vec3 micro=(vec3(0.,n1.y,n1.x)*w.x+vec3(n2.x,0.,n2.y)*w.y+vec3(n3.xy,0.)*w.z)*emboss*2.;
	float grain_rough=dot(w,vec3(texture(wear,u).r,texture(wear,v).r,texture(wear,s).r));
	// The diffuse stock and roughness atlas are separate scans. Keep the
	// original metre scale of the joinery, independently of its viewing angle.
	vec2 plane=axis.x>axis.y && axis.x>axis.z?u:(axis.y>axis.z?v:s);
	float glaze=texture(wear,plane*.324+vec2(.17,.81)).r;
	float recess=clamp((1.-grain_strength)*.874+length(micro)*.37+(glaze-.48)*.296,.0,.57);
	float bevel=smoothstep(.021,.146,length(fwidth(NORMAL)))*smoothstep(.28,.69,1.-grain_rough);
	vec3 grit=mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*micro;
	NORMAL=normalize(NORMAL+grit*(FRONT_FACING?1.:-1.));
	AO=1.-.58*recess;
	AO_LIGHT_AFFECT=.27;
	ALBEDO=floorboards?pow(raw,vec3(2.2))*vec3(.82,.92,1.22):hue.rgb*grain_strength;
	ALBEDO*=1.-recess*.13+(glaze-.5)*.084;
	ALBEDO=mix(ALBEDO,mix(ALBEDO*1.11,vec3(.482,.40,.319),.32),metal*.39*bevel);
	ROUGHNESS=clamp(rough+(grain_rough-.48)*.39+(glaze-.5)*.126+recess*.126-.148*metal*bevel,.159,.98);
	METALLIC=clamp(metal*(1.+.093*bevel-.067*recess),.0,.91);
	SPECULAR=metal>.4?.67:.31;
	// Highlights come from scene lights and probe reflections, not a self-lit metal.
}
