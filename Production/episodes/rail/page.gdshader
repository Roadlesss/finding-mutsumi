shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene:hint_screen_texture,repeat_disable,filter_linear;
uniform sampler2D cast_matte:hint_default_black,filter_linear,repeat_disable;
uniform float battle=0.;
uniform float iris=0.;
uniform float rush=0.;
uniform float pulse_time=0.;
uniform float trial=0.;
uniform float crack=0.;
uniform float beat=0.;
float y(vec3 p){return dot(p,vec3(.275,.617,.108));}
float tooth(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+31.32);return fract((q.x+q.y)*q.z);}
vec3 stock(vec2 pt){return textureLod(scene,pt,0.).rgb;}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 px=SCREEN_PIXEL_SIZE*max(1.,1./(SCREEN_PIXEL_SIZE.y*971.));
	vec2 p=uv/px;
	vec3 raw=stock(uv);
	vec3 l=stock(uv-px*vec2(1.19,.31));
	vec3 r=stock(uv+px*vec2(1.19,.31));
	vec3 t=stock(uv-px*vec2(.31,1.19));
	vec3 b=stock(uv+px*vec2(.31,1.19));
	vec3 lap=abs(raw*4.-l-r-t-b);
	float edge=max(length(l-r),length(t-b))+.517*length(lap);
	float ink=smoothstep(.153,.694,edge);
	float lum=y(raw);
	float warm=clamp(raw.r-raw.b,0.,1.);
	float idle=tooth(floor(p*1.14));
	vec2 axis=mat2(vec2(.866,.5),vec2(-.5,.866))*p;
	float pitch=mix(5.23,7.67,battle);
	float spot=length(fract(axis/pitch)-.5);
	float shadow=1.-smoothstep(.085,.721,lum);
	float dotgrid=1.-smoothstep(.337*shadow,.337*shadow+.159,spot);
	vec3 paper=vec3(1.,.914,.737);
	vec3 wash=mix(vec3(.06275,.10196,.2),vec3(.0392,.0392,.051),battle);
	vec3 pal=clamp((raw-.278)*1.134+.284,vec3(.0),vec3(1.));
	pal=mix(vec3(y(pal)),pal,1.218);
	pal=clamp(pal,vec3(.0),vec3(1.));
	pal=mix(pal,floor(pal*7.889+.5)/7.889,.416);
	pal=pal*paper+vec3(.031,.018,.027)+.043*warm*vec3(1.,.077,.019);
	vec3 pulp=mix(vec3(.041,.013,.039),vec3(.851,.11765,.1647),smoothstep(.047,.373,lum));
	pulp=mix(pulp,vec3(.91,.722,.294),smoothstep(.492,.817,lum));
	pulp=mix(pulp,vec3(1.,.969,.842),smoothstep(.764,.968,lum));
	vec3 action=mix(raw,pulp,.243+.419*shadow);
	pal=mix(pal,action,battle);
	pal=mix(pal,wash,dotgrid*shadow*mix(.327,.619,battle));
	pal+=vec3(.051,.054,.033)*(idle-.5);
	pal=mix(pal,vec3(.039,.039,.051),ink*.651);
	float fold=pow(max(.0,1.-abs(uv.x-.5)*2.),.314);
	pal*=.861+fold*.158;
	if(crack>.001){
		vec2 d=(uv-vec2(.521,.453))*vec2(1.81,1.);
		float cuts=step(.627,fract(atan(d.y,d.x+.00001)*18.+beat))*.278;
		float pulp_mask=step(.46,lum+cuts*.82);
		float tones=mix(pulp_mask,1.-pulp_mask,step(.43,beat));
		pal=mix(pal,vec3(tones),crack);
	}
	float face=textureLod(cast_matte,uv,0.).r;
	if(trial>.0){
		float wings=1.-smoothstep(.195,.337,uv.x);
		float vignette=1.-smoothstep(.067,.193,uv.y);
		vec3 deep=vec3(.074,.042,.075);
		// Separate the signed die cuts from the red cabin and the lit ceiling.
		pal=mix(pal,deep,clamp(.061+.463*wings+.41*vignette,.0,.795)*trial);
		raw*=vec3(1.076,1.079,1.108);
	}
	// A burgundy roll-off in the aisle, expanding to asymmetric ink cuts
	// at the proscenium during a reply. No extra scene copy or UI tint.
	vec2 w=abs(uv-.5)*2.;
	float rim=smoothstep(.59,1.79,dot(w,w));
	pal=mix(pal,pal*vec3(.793,.626,.694)+vec3(.048,.003,.009),rim*.875);
	pal+=(tooth(FRAGCOORD.xy+floor(pulse_time*18.))-.5)*(.011+.009*rim);
	if(iris>.001){
		float tip=.051+.023*rush;
		float cut=min(min(uv.x+.226*(1.-uv.y),1.-uv.x+.152*uv.y),min(uv.y+.185*uv.x+.009,1.-uv.y+.336*(1.-uv.x)));
		float pressed=1.-smoothstep(tip*iris,tip*iris+.0022,cut);
		float slash=1.-smoothstep(.0015,.0037,abs(cut-tip*iris-.004));
		vec3 fibre=vec3(.018,.009,.031)+.028*vec3(.962,.525,.717)*(1.-smoothstep(.24,.382,spot));
		pal=mix(pal,fibre,pressed*iris);
		pal=mix(pal,vec3(.681,.042,.101),slash*iris*.754);
		if(rush>.004){
			vec2 z=uv-vec2(.51,.429);
			float a=atan(z.y,z.x+.0001)*56.;
			float seed=tooth(vec2(floor(a),floor(12.*pulse_time)));
			float lines=(1.-smoothstep(.009,.079,abs(fract(a)-seed)))*step(.52,seed);
			float lapse=smoothstep(.845+.079*seed,1.05,max(w.x,w.y));
			pal=mix(pal,mix(fibre,paper,step(.863,seed)),lapse*lines*rush);
		}
	}
	pal=mix(pal,raw,clamp(face,.0,1.));

	COLOR=vec4(pal,1.);
}
