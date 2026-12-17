shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D pigment:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rough:filter_linear_mipmap,repeat_enable;
uniform sampler2D patina:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D grit:filter_linear_mipmap,repeat_enable;
uniform vec4 dye:source_color;
uniform float size=1.3;
uniform float strength=.68;
uniform float polish=.25;
uniform float metal=.02;
uniform float bump=.43;
uniform float luminosity=0.;
uniform bool stone=false;
uniform bool timber=false;
uniform bool cloth=false;
uniform bool lacquer=false;
uniform bool masonry=false;
uniform bool bronze=false;
uniform bool coach=false;
varying vec3 xyz;
varying vec3 n;
varying vec3 eye_tangent;
varying vec3 eye_side;
varying vec3 eye_axis;
varying float height;
void vertex(){
	vec3 scales=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	// Object space mapping holds to moving wheels, hinged boards and trim.
	xyz=VERTEX*(stone?scales:vec3(1.))/size;
	if(timber)xyz*=vec3(.32,2.93,1.21);
	if(cloth)xyz*=vec3(.773,1.,.91);
	n=NORMAL;
	height=VERTEX.y;
	eye_tangent=normalize(MODELVIEW_MATRIX[0].xyz);
	eye_side=normalize(MODELVIEW_MATRIX[1].xyz);
	eye_axis=normalize(MODELVIEW_MATRIX[2].xyz);
}
void fragment(){
	vec3 a_normal=normalize(n);
	vec3 w=pow(abs(a_normal),vec3(5.));
	w/=max(.001,dot(w,vec3(1.)));
	vec2 a=xyz.zy+vec2(.63,.13);
	vec2 b=xyz.xz+vec2(.72,.23);
	vec2 c=xyz.xy+vec2(.03,.81);
	vec2 d=vec2(xyz.x-.681*xyz.z,xyz.y+.739*xyz.z+.248*xyz.x);
	vec2 fine=d*(stone?2.326:3.821);
	vec2 brush=texture(patina,fine).rg*2.-1.;
	float marks=texture(grit,fine).r;
	vec3 sample_tint=texture(pigment,a).rgb*w.x+texture(pigment,b).rgb*w.y+texture(pigment,c).rgb*w.z;
	float sunlight=dot(sample_tint,vec3(.27,.576,.154));
	float neutral=stone?(masonry?.157:.148):(cloth?.071:.075);
	float tone=clamp(1.+(sunlight-neutral)*(stone?2.514:4.335),.344,1.734);
	vec3 base=dye.rgb*mix(1.,tone,strength);
	vec2 u=texture(grain,a).rg*2.-1.;
	vec2 v=texture(grain,b).rg*2.-1.;
	vec2 s=texture(grain,c).rg*2.-1.;
	vec3 delta=vec3(0.,u.y,u.x)*w.x+vec3(v.x,0.,v.y)*w.y+vec3(s.x,s.y,0.)*w.z;
	float wear=texture(rough,a).r*w.x+texture(rough,b).r*w.y+texture(rough,c).r*w.z;
	float salt=texture(grit,d*.417).r;
	float fade=mix(.936,1.054,marks)+.123*(salt-.776);
	// Curvature from the *unperturbed* view normal, divided by the
	// footprint in metres. Scratches stay on real bevels when zoomed.
	float du=max(length(dFdx(VERTEX)),.0001);
	float dv=max(length(dFdy(VERTEX)),.0001);
	float bend=length(dFdx(NORMAL))/du+length(dFdy(NORMAL))/dv;
	float lips=smoothstep(stone?3.7:9.9,stone?24.:76.,bend);
	float abrasion=lips*(.14+.77*smoothstep(.54,.92,marks));
	float ox=smoothstep(.89,.978,wear)*smoothstep(.73,.94,marks);
	float dirt=1.-smoothstep(-.173,masonry?1.147:.372,height);
	if(stone){
		float grime=clamp(.13*(1.-salt)+.107*ox,0.,1.);
		base=mix(base,sample_tint+.018,grime);
		base*=mix(vec3(1.),vec3(.811,.76,.629),dirt);
		base*=.876+.173*marks;
	}
	if(timber){
		float ring=xyz.y*127.+xyz.z*26.+2.1*sin(xyz.x*8.+xyz.z*2.61)+23.*(marks-.71);
		float streak=cos(ring)*.065;
		base*=vec3(.981,.92,.871)+streak;
	}
	if(coach || bronze){
		float wear_mask=abrasion*(.314+.451*ox);
		vec3 exposed=mix(vec3(.592,.431,.238),vec3(.513,.548,.56),metal);
		base=mix(base,exposed,wear_mask*(lacquer?.277:.487));
		if(bronze)base=mix(base,vec3(.06,.239,.174),ox*.341);
		if(coach)base*=mix(1.,.82,dirt*salt);
	}
	vec3 local=vec3(brush.x,brush.y,-.681*brush.x+.739*brush.y);
	vec3 slope=delta*bump+(local-a_normal*dot(local,a_normal))*(stone?.227:(lacquer?.035:.099));
	mat3 to_view=mat3(eye_tangent,eye_side,eye_axis);
	NORMAL=normalize(NORMAL+to_view*slope);
	ALBEDO=base*fade*mix(1.,1.085,abrasion);
	METALLIC=clamp(metal+abrasion*.07,.0,.944);
	float polish0=lacquer?.214:polish;
	ROUGHNESS=clamp(mix(polish0,wear,strength*.59)+.131*(marks-.737)-.076*abrasion,.115,.974);
	CLEARCOAT=lacquer?.844:(bronze?.323:.0);
	CLEARCOAT_ROUGHNESS=lacquer?.154+.06*(marks-.817):.35;
	SPECULAR=cloth?.234:(stone?.289:.472);
	AO=clamp((.849+.189*smoothstep(.04,.17,sunlight))*(1.-(stone?.247:.112)*dirt)*(1.-.067*ox),.537,1.);
	AO_LIGHT_AFFECT=.357;
	EMISSION=base*luminosity;
}
