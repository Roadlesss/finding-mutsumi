shader_type spatial;
render_mode unshaded,cull_disabled;

uniform vec3 color : source_color;
uniform int stock = 0;
uniform float light = 0.0;
uniform float dazed = 0.0;
varying vec3 millimetres;

void vertex() {
	millimetres=VERTEX;
}

void fragment() {
	vec3 n=normalize(NORMAL)*(FRONT_FACING?1.0:-1.0);
	float lit=dot(n,normalize(vec3(-.49,.80,.53)));
	float fold=.52+.27*smoothstep(-.35,-.19,lit)+.25*smoothstep(.22,.31,lit);
	float rim=pow(1.-max(0.,dot(n,VIEW)),3.);
	vec3 c=color*fold;
	if(stock==1){
		vec3 r=reflect(-VIEW,n);
		float spec=smoothstep(.73,.84,sin(4.1*r.x-2.4*r.y));
		c+=vec3(1.,.71,.33)*(.14*rim+.30*spec+.052);
	} else if(stock==2){
		c+=vec3(.021,.027,.055)*rim;
		float rib=sin((millimetres.x+millimetres.y)*1.16);
		c*=.965+.035*rib*(1.-smoothstep(.45,2.91,length(fwidth(millimetres))));
	} else if(stock==3){
		c=mix(color*(1.36+1.84*light),vec3(.12,1.42,1.08),dazed);
	} else if(stock==4){
		c=color*(.83+.67*light)*(1.-.66*dazed);
	} else {
		c+=vec3(.078,.06,.101)*rim;
	}
	float reflected=.06+.123*light+.12*rim;
	vec3 cool=vec3(.35,.735,.91);
	vec3 dyed=c*cool*reflected+vec3(.002,.008,.014)*rim;
	if(stock==3) dyed=mix(vec3(2.31,.114,.042)*(1.+light),vec3(.121,1.13,.933),dazed);
	if(stock==4) dyed=mix(vec3(.77,.136,.047)*(1.+1.4*light),vec3(.081,.38,.37),dazed);
	// Translucent vellum stretched over the lantern. On its fixed
	// iris the crease lines radiate from the hole in the paper.
	if(stock==4 && millimetres.z>322.){
		vec2 p=(millimetres.xy-vec2(.0,283.))/91.;
		float angle=atan(p.y,p.x);
		float radius=length(p);
		float ink=.42+.17*sin(angle*79.+radius*7.31)+.214*cos(angle*117.+sin(7.*angle)+radius*11.)+.106*sin(251.*angle+radius*5.);
		float radial=smoothstep(.09,.704,radius);
		vec3 warm=mix(vec3(.91,.376,.171),vec3(.428,.072,.024),radial);
		warm+=vec3(.583,.187,.043)*pow(max(.0,ink),1.56)*(1.-smoothstep(.0,.061,fwidth(angle)));
		warm*=1.-.87*smoothstep(.779,.976,radius);
		warm+=vec3(.376,.142,.049)*exp(-abs(radius-.747)*70.);
		dyed*=mix(warm,vec3(.86,1.,1.),dazed);
	}
	ALBEDO=dyed;
}
