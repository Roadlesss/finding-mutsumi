shader_type spatial;
render_mode unshaded;

uniform vec3 pigment : source_color;
uniform int finish = 0;
varying vec3 p;
varying vec3 line_of_sight;

void vertex() {
	p = VERTEX;
	// Parallax in the optical stack follows the viewer in lens-local space.
	vec3 to_camera = -(MODELVIEW_MATRIX * vec4(VERTEX,1.0)).xyz;
	line_of_sight = normalize(transpose(mat3(MODELVIEW_MATRIX))*to_camera);
}

float band(float v, float center, float width, float penumbra) {
	return 1.0-smoothstep(width,width+penumbra,abs(v-center));
}
float spot(vec2 q,vec2 center,float r) {
	return 1.0-smoothstep(r,r+.021,length(q-center));
}

vec3 optics() {
	vec2 uv=vec2(-p.x-3.0,p.y+4.92)/18.37;
	vec2 iris=uv+vec2(-line_of_sight.x,line_of_sight.y)*.24;
	float r=length(iris);
	float u=length(uv);
	float az=atan(iris.y,iris.x);
	float a=az+.87*r;
	float wedge=fract(a*1.432395+.34);
	float aperture=r*cos(mod(az+.349066,.698132)-.349066);
	vec3 base=mix(vec3(.002,.006,.018),vec3(.008,.12,.171),smoothstep(.32,.77,r));
	base+=vec3(.012,.042,.06)*(.2+.8*wedge)*smoothstep(.39,.43,r);
	base*=.12+.88*smoothstep(.344,.37,aperture);
	base+=vec3(.11,.28,.35)*band(aperture,.366,.005,.014);
	base+=vec3(.06,.31,.29)*band(r,.754,.004,.017)*smoothstep(-.76,.18,-iris.y);
	base+=vec3(.21,.10,.33)*band(r,.57,.01,.066)*(.5+.5*sin(az-.86));
	float blue=clamp(.64-uv.y*.94+.53*uv.x,0.,1.);
	base+=vec3(.025,.16,.23)*blue*smoothstep(.35,.78,u);
	base+=vec3(.18,.035,.22)*smoothstep(.71,1.,u)*(.5+.5*sin(az));
	base+=vec3(.08,.49,.46)*band(u,.93,.006,.026)*smoothstep(.02,.55,-uv.y+uv.x);
	vec2 light=uv+vec2(-line_of_sight.x,line_of_sight.y)*.68;
	float reflection=light.y-.41*light.x+.095*light.x*light.x;
	float feather=1.-smoothstep(.72,1.,u);
	base+=feather*vec3(.31,.62,.69)*band(reflection,.61,.105,.038)*(.3+.6*blue);
	base+=feather*vec3(.29,.48,.57)*band(reflection,.419,.017,.021);
	base+=feather*vec3(.16,.12,.37)*band(reflection,-.46,.041,.061);
	base+=vec3(.86,1.0,.98)*spot(light,vec2(-.35,.53),.088);
	base+=vec3(.52,.78,.85)*spot(light,vec2(-.19,.61),.031);
	base+=vec3(.12,.64,.57)*spot(light,vec2(.41,-.55),.051);
	base+=vec3(.31,.08,.07)*spot(light,vec2(.16,-.23),.062);
	base+=vec3(.22,.48,.61)*band(u,.84,.01,.02)*smoothstep(.8,1.,sin(az+1.1));
	return base*(1.-.7*smoothstep(.94,1.,u));
}

void fragment() {
	vec3 n=normalize(NORMAL);
	vec3 r=reflect(-VIEW,n);
	float value=dot(n,normalize(vec3(-.42,.79,.59)));
	float glaze=pow(1.-max(0., dot(n,VIEW)),3.0);
	float lit=.42+.22*smoothstep(-.62,-.12,value)+.35*smoothstep(.04,.19,value)+.14*smoothstep(.77,.93,value);
	vec3 base=pigment*lit;
	if (finish==1 || finish==2) {
		// Reflected strips of sky, curtains and sunlight broken into broad paint bands.
		float card=r.x+.29*r.z+.18*r.y;
		float sky=smoothstep(.16,.23,r.y)+.38*smoothstep(.57,.83,r.y);
		float window=band(card,.13,.093,.067)+.61*band(card,-.49,.049,.068);
		float seam=band(r.y,.24,.027,.016)+.52*band(r.y,-.16,.012,.038);
		float shine=window*.32+seam*.21+glaze*.46;
		base=pigment*(.36+.48*lit+.29*sky+.29*window);
		base+=vec3(.86,.915,1.)*shine*(finish==1?.47:.14);
		base+=vec3(1.,.84,.62)*pow(max(0.,dot(r,normalize(vec3(-.4,.72,.54)))),31.)*(finish==1?.48:.17);
		base+=vec3(.043,.061,.085)*smoothstep(.36,.62,sky);
		base*=vec3(.86,.89,.91);
		if (finish==2) base*=.78;
	} else if (finish==3) {
		vec2 q=vec2(p.x+p.z*.81,p.y)*3.26;
		vec2 grain=q+.26*sin(q.yx*2.81)+.13*cos(q*7.61);
		float bump=sin(grain.x+grain.y)*cos(grain.x-grain.y);
		float fade=1.-smoothstep(1.,5.4,length(fwidth(q)));
		base*=1.+.25*bump*fade;
		base+=vec3(.06,.079,.073)*smoothstep(.12,.78,glaze);
		base*=.57+.43*smoothstep(27.,47.,length(vec2(p.x+3.,p.y+4.92)));
	} else if (finish==4) {
		base=optics();
	} else if (finish==5) {
		float line=p.x-.57*p.y;
		base=pigment*(.39+.71*smoothstep(20.,33.,p.y));
		base+=vec3(.029,.15,.16)*band(fract(line/23.0),.29,.09,.065);
		base+=vec3(.157,.31,.31)*band(fract(line/23.0),.428,.019,.016);
		base+=vec3(.11,.24,.33)*glaze;
	} else if (finish==6) {
		base=pigment*(.53+.49*smoothstep(-.19,.28,value));
		base+=vec3(.93,.85,.74)*(.06*glaze+.19*pow(max(dot(r,normalize(vec3(-.21,.83,.52))),0.),18.));
	} else if (finish==7) base=pigment;
	// A gradual shoulder keeps top chromes from clipping to featureless white.
	vec3 hot=max(base-vec3(.68),vec3(0.));
	ALBEDO=min(base,vec3(.68))+.33*hot/(hot+.33);
}
