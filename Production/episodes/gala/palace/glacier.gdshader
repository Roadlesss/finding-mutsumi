shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
uniform sampler2D sheet_tone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D behind:hint_screen_texture,repeat_disable,filter_linear_mipmap;
uniform sampler2D depth:hint_depth_texture,repeat_disable,filter_nearest;
varying vec3 point;
varying vec3 face;
void vertex(){
	point=VERTEX;
	face=NORMAL;
}
float linear_depth(vec2 uv,mat4 inv){
	vec3 ndc=vec3(uv*2.-1.,textureLod(depth,uv,0.).r);
	vec4 p=inv*vec4(ndc,1.);
	return -p.z/p.w;
}
void fragment(){
	vec3 f=abs(face);
	vec3 ax=f.x>max(f.y,f.z)?vec3(0.,0.,1.):vec3(1.,0.,0.);
	vec3 ay=f.y>max(f.x,f.z)?vec3(0.,0.,1.):vec3(0.,1.,0.);
	vec2 plane=vec2(dot(point,ax),dot(point,ay))*.633;
	float froth=texture(sheet_rough,plane).r;
	vec2 detail=texture(sheet_normal,plane).rg*2.-1.;
	float vein=texture(sheet_tone,plane).r;
	vec3 n=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*(ax*detail.x+ay*detail.y)*.163);
	float d=max(.2,-VERTEX.z);
	vec3 bend=refract(-VIEW,n,.7633);
	vec2 offset=(bend.xy+VIEW.xy)*min(.086,.225/d);
	vec2 ref_uv=SCREEN_UV+offset;
	vec2 soft=min(ref_uv,1.-ref_uv);
	float weight=smoothstep(.0,.019,min(soft.x,soft.y))*step(d+.009,linear_depth(ref_uv,INV_PROJECTION_MATRIX));
	vec2 warped=SCREEN_UV+offset*weight;
	vec3 reflected=reflect(-VIEW,n);
	vec3 r=mat3(INV_VIEW_MATRIX)*reflected;
	float cosine=max(.0,dot(n,VIEW));
	float fresnel=.018+(.982*pow(1.-cosine,4.871));
	float edge=smoothstep(.0,.57,1.-cosine);
	vec3 view=textureLod(behind,warped,1.06+froth*1.35).rgb;
	view*=vec3(.169,.621,.882);
	vec3 inner=mix(vec3(.004,.042,.103),vec3(.132,.516,.613),vein);
	float ridge=pow(max(.0,dot(r,normalize(vec3(.42,.71,-.37)))),29.);
	float amber=pow(max(.0,dot(r,normalize(vec3(.17,.66,.714)))),26.);
	float crown=1.-smoothstep(.001,.019+fwidth(r.y),abs(r.y-.426));
	vec3 highlight=vec3(1.,.913,.728)*(.752*amber+.158*crown)+vec3(.438,.827,1.)*ridge;
	vec3 blue=vec3(.341,.789,1.);
	ALBEDO=inner*(.37+.284*edge);
	EMISSION=(.67-.464*fresnel)*view+inner*.316+blue*(.113+.547*fresnel+.051*edge)+highlight;
	SPECULAR=.82;
	METALLIC=.168;
	ROUGHNESS=.054+froth*.091;
	NORMAL=n;
}
