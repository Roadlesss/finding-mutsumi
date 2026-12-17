shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D sheet_tone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform int kind=0;
instance uniform float caught=0.;
varying vec3 point;
varying vec3 face;
void vertex(){
	point=VERTEX;
	face=NORMAL;
}
void fragment(){
	vec3 n = normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	vec3 f = abs(face);
	vec3 ax=f.x>max(f.z,f.y)?vec3(0.,0.,1.):vec3(1.,0.,0.);
	vec3 ay=f.y>max(f.x,f.z)?vec3(0.,0.,1.):vec3(0.,1.,0.);
	vec2 uv=vec2(dot(point,ax),dot(point,ay))*.893;
	float strain=texture(sheet_rough,uv).r;
	vec2 grains=texture(sheet_normal,uv).rg*2.-1.;
	vec3 filaments=texture(sheet_tone,uv).rgb;
	float vein=dot(filaments,vec3(.55,.27,.18));
	float jitter=kind>=2?.014:(kind==1?.052:.19);
	vec3 detail=ax*grains.x+ay*grains.y;
	n=normalize(n+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*detail*jitter);
	vec3 ray=reflect(-VIEW,n);
	vec3 r=mat3(INV_VIEW_MATRIX)*ray;
	float fade=1.-max(.0,dot(n,VIEW));
	float edge=pow(fade,3.1);
	float dusk=smoothstep(-.58,.093,r.y);
	float pane=smoothstep(.716,.907,abs(r.x))*(1.-smoothstep(.0,.473,abs(r.y-.169)));
	vec3 dark=vec3(.021,.018,.047);
	vec3 blue=vec3(.285,.494,.683);
	vec3 gold=vec3(1.,.555,.218);
	vec3 room=mix(dark,vec3(.396,.124,.042),dusk)+blue*pane*.69;
	float crystal_rim=1.-smoothstep(.006,.042+fwidth(r.y),abs(r.y-.521));
	float lower_rim=1.-smoothstep(.009,.067+fwidth(r.y),abs(r.y+.139));
	room+=gold*(.562*crystal_rim+.237*lower_rim);
	float glint=pow(max(.0,dot(r,normalize(vec3(.29,.82,-.44)))),23.);
	glint+=pow(max(.0,dot(r,normalize(vec3(-.61,.59,.76)))),46.);
	vec3 shine=glint*vec3(1.,.936,.784);
	if(kind>=2){
		ALBEDO=kind==2?vec3(.81,.887,.971):vec3(.722,.74,.774);
		ROUGHNESS=(kind==2?.094:.165)+strain*.065;
		METALLIC=kind==2?.91:.84;
		EMISSION=room*(.2+.24*dusk)+shine*.698;
		if (kind==3){
			float streak=1.-smoothstep(.003,.064,abs(r.x+.426-r.y*.523));
			EMISSION+=caught*(shine*1.81+gold*(edge*.607+streak*.574+.048));
		}
	}else{
		float zone=smoothstep(.756,1.913,point.y);
		vec3 glass=mix(vec3(.041,.184,.271),vec3(.154,.405,.561),zone);
		if(kind==1)glass=vec3(.332,.543,.753);
		ALBEDO=glass*(.621+vein*.557)+vec3(.207,.326,.379)*vein;
		ROUGHNESS=.066+strain*.114;
		METALLIC=.206;
		EMISSION=glass*(.242+.731*edge)+blue*(.131+edge*.487)+room*.118+shine*.781;
		RIM=.38;
		RIM_TINT=.813;
	}
	SPECULAR=.713;
	NORMAL=n;
}
