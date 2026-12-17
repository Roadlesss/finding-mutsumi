shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx,cull_disabled;
uniform vec4 hue:source_color;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D ridge:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D gloss:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bead:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D dust:filter_linear_mipmap,repeat_enable;
uniform float width=1.;
uniform float midtone=.5;
uniform float relief=.27;
uniform float varnish=.4;
uniform float alloy=.08;
uniform float lacquer=.05;
uniform int style=0;
uniform float wick=0.;
varying vec3 xyz;
varying vec3 normal_model;
varying vec3 position;
varying float height;

// Style 13 uses the same maps as the woodwork on the cut paper foliage.
// Share a spatial shader so desk props and MultiMesh plants don't compile
// competing pipeline families for the same cascaded light and probe passes.
// Kind 0 covers foliage, 1..4 caps, gills and stipes, 5 petals, 6 fibre.
uniform int kind=0;
uniform float breeze=.003;
uniform float contrast=1.;
uniform bool cushion=false;
uniform bool blade=false;
varying vec3 axis;
varying float age;

void vertex(){
	xyz=VERTEX/width;
	height=VERTEX.y;
	normal_model=abs(NORMAL);
	position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=MODEL_NORMAL_MATRIX*NORMAL;
	age=0.;
	if(style==13 && kind==0){
		vec3 w=position;
		float wind=sin(w.x*2.2+w.z*3.7+TIME*1.76)+.48*cos(w.z*6.3+TIME*2.82);
		VERTEX.x+=breeze*wind*smoothstep(-.01,.158,VERTEX.y);
		VERTEX.y+=breeze*.36*wind;
	}else if(style==13){
		vec3 root=MODEL_MATRIX[3].xyz;
		age=fract(sin(dot(root,vec3(2.713,.817,4.272)))*784.31);
		// Moving with the wind as one flower, including the stamens.
		float wind=sin(root.z*3.71+root.x*2.42+TIME*1.863)*.61+cos(TIME*.883+root.x*5.41)*.39;
		if(kind>=5){
			float tip=smoothstep(.0,.183,length(VERTEX));
			VERTEX.z+=wind*.013*tip;
			VERTEX.y+=wind*.008*tip*tip;
		}
	}
}

void fragment(){
	if(style==13 && kind==0){
		vec3 a=pow(abs(normal_model),vec3(4.));
		a/=max(.0001,dot(a,vec3(1.)));
		vec3 q=xyz/(cushion?.37:.248);
		vec3 green=texture(grain,q.zy).rgb*a.x+texture(grain,q.xz).rgb*a.y+texture(grain,q.xy).rgb*a.z;
		vec3 m1=texture(ridge,q.zy).rgb-.5;
		vec3 m2=texture(ridge,q.xz).rgb-.5;
		vec3 m3=texture(ridge,q.xy).rgb-.5;
		vec3 detail=(vec3(0.,m1.y,m1.x)*a.x+vec3(m2.x,0.,m2.y)*a.y+vec3(m3.xy,.0)*a.z);
		float rough=dot(a,vec3(texture(gloss,q.zy).r,texture(gloss,q.xz).r,texture(gloss,q.xy).r));
		vec3 n=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*detail*contrast);
		NORMAL=n*(FRONT_FACING?1.:-1.);
		float light=cos(6.1*position.x+1.7*position.y+TIME*.24)+cos(position.z*5.87+position.y*7.13+sin(position.x*5.11)+1.6);
		float fibre_light=dot(green,vec3(.17,.69,.14));
		float stain=(fibre_light-.486)*1.67*contrast+light*.093;
		float shade=smoothstep(-.42,.77,axis.y);
		vec3 dyed=hue.rgb*clamp(1.+stain,.32,1.69);
		if(cushion)dyed=mix(dyed*vec3(.37,.491,.717),pow(max(green,vec3(.0)),vec3(2.21))*vec3(.163,.711,.467),.53);
		if(blade){
			float v=smoothstep(.0,.091,xyz.y);
			dyed*=mix(vec3(.27,.39,.28),vec3(1.31,1.26,.99),v);
			BACKLIGHT=dyed*.16;
		}
		ALBEDO=dyed*mix(vec3(.46,.56,.61),vec3(.94,1.08,.92),shade);
		float rim=pow(max(.0,1.-abs(dot(n,VIEW))),3.4);
		EMISSION=dyed*(.034+rim*(blade?.24:.143));
		ROUGHNESS=clamp(rough*.64+.23,.34,.98);
		RIM=cushion?.23:.115;
		RIM_TINT=.84;
		float foot=1.-smoothstep(-.054,blade?.091:.158,xyz.y);
		AO=clamp(.96-.214*foot-.119*(1.-shade)+(rough-.51)*.09,.473,1.);
		AO_LIGHT_AFFECT=.284;
		SPECULAR=.28;
	}else if(style==13){
		vec3 w=pow(abs(normal_model),vec3(4.));
		w/=max(.0001,dot(w,vec3(1.)));
		vec3 q=xyz/(kind==1?.211:(kind>4?.143:.169));
		vec3 f=texture(grain,q.zy).rgb*w.x+texture(grain,q.xz).rgb*w.y+texture(grain,q.xy).rgb*w.z;
		vec3 s1=texture(ridge,q.zy).rgb-.5;
		vec3 s2=texture(ridge,q.xz).rgb-.5;
		vec3 s3=texture(ridge,q.xy).rgb-.5;
		float nap=dot(w,vec3(texture(gloss,q.zy).r,texture(gloss,q.xz).r,texture(gloss,q.xy).r));
		vec3 local_vector=vec3(.0,s1.y,s1.x)*w.x+vec3(s2.x,.0,s2.y)*w.y+vec3(s3.xy,.0)*w.z;
		vec3 normal=normalize(NORMAL+(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX)*local_vector*3.15);
		NORMAL=normal*(FRONT_FACING?1.:-1.);
		float fibre_light=dot(f,vec3(.278,.565,.157))-.691;
		float speckle=clamp(1.+fibre_light*3.217+(nap-.729)*.164,.53,1.48);
		float tilt=smoothstep(.126,.289,xyz.y);
		float up=smoothstep(-.63,.71,axis.y);
		float rim=pow(max(.0,1.-abs(dot(NORMAL,VIEW))),2.71);
		vec3 colour=hue.rgb;
		if(kind==1){
			// The crown softens toward its curled, ochre underside.
			float v=smoothstep(.173,.289,xyz.y);
			float lip=1.-smoothstep(.0,.038,xyz.y-.167);
			float stipple=sin(q.z*24.+age*4.)*cos(q.x*28.+q.y*11.);
			colour=mix(colour*vec3(1.094,.903,.722),colour*vec3(.801,.538,.669),v);
			colour+=lip*vec3(.052,.027,.017);
			colour*=.91+.21*age+.057*stipple;
		}else if(kind==2){
			colour*=vec3(1.,.93,.91)*(.624+.376*tilt);
		}else if(kind==3){
			colour*=mix(vec3(.58,.37,.28),vec3(.99,1.,.88),smoothstep(.034,.181,length(xyz.xz)));
		}else if(kind==4){
			colour*=mix(vec3(.54,.37,.28),vec3(.99,1.,.91),smoothstep(-.01,.107,xyz.y));
		}else if(kind==5){
			float r=length(xyz.xz);
			float age_rim=sin(age*6.+q.x*9.+q.y*11.)*.05;
			colour*=mix(vec3(.74,.41,.28),vec3(1.11,1.05,1.08),smoothstep(.015,.158,r));
			colour*=1.+age_rim;
			colour+=vec3(.081,.021,.034)*smoothstep(.117,.192,r);
		}else if(kind==6){
			colour*=.983+.144*age;
		}
		vec3 swatch=colour*mix(.71,1.08,up)*speckle;
		ALBEDO=swatch;
		BACKLIGHT=swatch*(kind==5?.14:.038);
		EMISSION=swatch*(.038+rim*(kind==5?.174:.092));
		ROUGHNESS=clamp(.29+nap*.809,.69,.97);
		float root=kind>=5?smoothstep(.002,.112,length(xyz)):smoothstep(-.012,.164,xyz.y);
		AO=clamp(.672+root*.295+(nap-.659)*.131,.566,1.);
		AO_LIGHT_AFFECT=.246;
		SPECULAR=.147;
		RIM=kind==5?.26:.161;
		RIM_TINT=.91;
	}else{
		vec3 weights=pow(abs(normal_model),vec3(6.));
		weights/=max(.0001,dot(vec3(1.),weights));
		vec2 yz=xyz.zy;
		vec2 xz=xyz.xz;
		vec2 xy=xyz.xy;
		vec3 albedo=texture(grain,yz).rgb*weights.x+texture(grain,xz).rgb*weights.y+texture(grain,xy).rgb*weights.z;
		vec3 nx=texture(ridge,yz).rgb-.5;
		vec3 ny=texture(ridge,xz).rgb-.5;
		vec3 nz=texture(ridge,xy).rgb-.5;
		vec3 slope=(vec3(0.,nx.y,nx.x)*weights.x+vec3(ny.x,0.,ny.y)*weights.y+vec3(nz.xy,0.)*weights.z)*relief*2.;
		float worn=dot(weights,vec3(texture(gloss,yz).r,texture(gloss,xz).r,texture(gloss,xy).r));
		float value=dot(albedo,vec3(.295,.575,.13));
		float change=clamp(1.+(value/max(midtone,.001)-1.)*1.63,.375,1.76);
		vec3 dye=hue.rgb*change;
		bool piano=style==6 || style==7;
		bool glazed=piano || style==8;
		vec2 detail=vec2(xyz.x-.487*xyz.z,xyz.y+.71*xyz.z+.182*xyz.x)*4.381;
		vec2 dust_normal=texture(bead,detail).xy*2.-1.;
		float nap=texture(dust,detail).r;
		float polish=texture(dust,detail*.318).r;
		float slope_x=length(dFdx(NORMAL))/max(length(dFdx(VERTEX)),.0001);
		float slope_y=length(dFdy(NORMAL))/max(length(dFdy(VERTEX)),.0001);
		float lip=smoothstep(24.,143.,slope_x+slope_y);
		float bevel=lip*(.076+.86*smoothstep(.68,.94,nap));
		float foot=1.-smoothstep(-.027,.157,height);
		slope+=vec3(dust_normal,-.487*dust_normal.x+.71*dust_normal.y)*(glazed?.033:.089);
		if(style==1){
			float striation=.6+.4*sin(xyz.z*174.+sin(xyz.x*35.+xyz.y*4.1)*2.6);
			dye*=vec3(1.+striation*.053,.97,.94);
		}
		if(style==2)dye=pow(albedo,vec3(1.84))*vec3(.92,.77,.73);
		if(style==3){
			float stain=.97+.024*sin(16.3*xyz.x+16.94*xyz.z+cos(xyz.y*18.7));
			dye*=stain;
		}
		if(glazed)dye=mix(hue.rgb,dye,piano?.056:.281);
		if(style==9)dye*=mix(.902,1.071,nap);
		if(style==10)dye=mix(hue.rgb,dye,.453);
		if(style==11)dye=mix(hue.rgb,dye,.313);
		if(style==5 || style==1 || style==0){
			vec3 worn_edge=style==5?vec3(.813,.524,.219):vec3(.439,.218,.109);
			dye=mix(dye,worn_edge,.153*bevel);
		}
		dye*=1.-foot*.056*polish;
		vec3 eye=normalize(VIEW);
		vec3 n=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*slope)*(FRONT_FACING?1.:-1.);
		vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-eye,n);
		float edge=pow(max(.0,1.-abs(dot(eye,n))),4.);
		float key=smoothstep(.4,.89,r.y+.15*r.x);
		float daylight=key*(1.-.68*smoothstep(.88,.98,cos(r.z*39.+position.x*1.41)))*(.81+.19*sin(14.*r.x));
		float glimmer=step(.1,r.y)*smoothstep(.95,.997,cos(r.z*13.11+r.x*5.));
		vec3 reflected=mix(vec3(.047,.068,.093),vec3(.86,.84,.61),daylight);
		if(style==5)EMISSION=dye*vec3(.23,.176,.146)*(.47+daylight+glimmer*.26);
		if(glazed)EMISSION=reflected*(.019+.211*edge)+vec3(.74,.83,.85)*glimmer*(.014+.084*edge);
		if(style==1)EMISSION=dye*.068*glimmer;
		if(wick>.0)EMISSION=dye*wick*(.938+.077*nap);
		ALBEDO=dye;
		NORMAL=n;
		ROUGHNESS=clamp(varnish+(worn-.51)*(glazed?.043:.34)+(nap-.71)*(glazed?.029:.133)-.043*bevel,.065,.98);
		AO=clamp(1.-foot*(glazed?.117:.233)+.09*(polish-.746)-.082*(1.-smoothstep(.29,1.,change)),.581,1.);
		AO_LIGHT_AFFECT=.313;
		METALLIC=alloy;
		SPECULAR=glazed?.69:.38;
		CLEARCOAT=lacquer;
		CLEARCOAT_ROUGHNESS=glazed?.086:.324;
	}
}
