shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;

uniform sampler2D roughness_chart:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain_chart:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D tone_chart:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 site;

void vertex(){site=VERTEX;}

void fragment(){
	vec2 uv=vec2(.5+atan(site.z,site.x)*.15915494,site.y*.988);
	// Keep the cylindrical seam out of the mip selection.
	float footprint=max(length(fwidth(site.xz)),.0001);
	vec2 ddx=vec2(footprint,.0),ddy=vec2(.0,max(.0001,fwidth(site.y)));
	float abrasion=textureGrad(roughness_chart,uv,ddx,ddy).r;
	vec2 grain=textureGrad(grain_chart,uv,ddx,ddy).rg*2.-1.;
	float wear=dot(textureGrad(tone_chart,uv,ddx,ddy).rgb,vec3(.22,.63,.15));
	vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	vec3 local=normalize(vec3(-site.z,.00001,site.x));
	n=normalize(n+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*(grain.x*local+vec3(.0,grain.y,.0))*.093);
	NORMAL=n;
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float fresnel=pow(max(0.,1.-abs(dot(VIEW,n))),2.4);
	float foot=smoothstep(.0,.115,site.y);
	float smoothness=1.-smoothstep(.055,.184,footprint);
	float window=pow(max(.001,dot(normalize(ray.xz+.00001),normalize(vec2(.92,-.397)))),59.);
	float return_light=smoothstep(.86,.993,abs(ray.z))*(1.-smoothstep(.0,.398,abs(ray.y-.069)));
	float glint=pow(max(.0,dot(ray,normalize(vec3(-.491,.191,.82)))),19.);
	vec3 wine=mix(vec3(.177,.006,.016),vec3(.465,.026,.017),.26+.47*wear+.18*ray.y);
	ALBEDO=wine*(.71+.29*foot);
	METALLIC=.53-.15*abrasion;
	ROUGHNESS=clamp(.175+.22*abrasion,.17,.582);
	SPECULAR=.591;
	CLEARCOAT=.557;
	CLEARCOAT_ROUGHNESS=.135;
	AO=.49+.51*foot;
	AO_LIGHT_AFFECT=.52;
	vec3 rim=vec3(1.,.49,.176)*(.16*fresnel+.173*window+.133*glint);
	vec3 lake=vec3(.066,.119,.192)*return_light*.361;
	EMISSION=(wine*(.145+.16*fresnel)+rim*smoothness+lake)*(.482+foot*.518);
}
