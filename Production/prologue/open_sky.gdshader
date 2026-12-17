shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash2(vec2 p) {
	vec3 p3=fract(p.xyx*vec3(.1031,.11369,.13787));
	p3+=dot(p3,p3.yzx+19.19);
	return fract((p3.x+p3.y)*p3.z);
}
float value(vec2 a){
	vec2 i=floor(a), f=fract(a);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1.)),f.x),f.y);
}
float cumulus(vec2 uv){
	float s=0.;
	mat2 b=mat2(vec2(1.83,1.21),vec2(-1.21,1.83));
	s+=value(uv)*.63;uv=b*uv;
	s+=value(uv)*.25;uv=b*uv;
	s+=value(uv)*.09;uv=b*uv;
	s+=value(uv)*.03;
	return s;
}
void fragment(){
	vec3 d=normalize(vec3(UV.x*2.-1.,.95-UV.y,.628));
	vec2 p=d.xz/max(.126,abs(d.y)+.22)*3.7+vec2(.028*TIME,1.);
	float height=max(d.y,0.);
	float shine=pow(max(0.,dot(normalize(vec3(.64,.59,1.)),d)),64.);
	vec3 sky=mix(vec3(.139,1.064,2.67),vec3(.012,.322,1.088),smoothstep(0.,.57,height));
	sky=mix(sky,vec3(.006,.113,.556),smoothstep(.44,1.,height));
	vec2 shape=p*vec2(.847,1.41);
	// Scalloped cumulus and a few broken strokes in the lit half.
	float cloud=cumulus(shape)-.238*height;
	float hatch=value(shape*vec2(3.4,19.7))-.5;
	float sheet=cloud+.009*hatch;
	float under=cumulus(shape+vec2(.094,.132))-.219*height;
	float lit=smoothstep(.462,.474,under);
	float pocket=smoothstep(.58,.594,sheet);
	vec3 body=mix(vec3(1.183,2.098,3.307),vec3(4.7,4.116,4.035),lit);
	body=mix(body,vec3(1.917,2.43,3.79),pocket*.697);
	body+=vec3(1.4,1.33,1.23)*(1.-smoothstep(.446,.48,sheet));
	sky=mix(sky,body,smoothstep(.438,.446,sheet));
	sky=mix(sky,vec3(1.22,2.45,3.58),.842*(1.-smoothstep(-.16,.093,d.y)));
	sky+=vec3(2.62,1.67,1.11)*shine;
	if(d.y<-.011){
		vec2 q=d.xz/max(.056,-d.y)*2.31+vec2(.027*TIME,4.);
		float bed=cumulus(q);
		sky=mix(sky,mix(vec3(.321,1.215,1.94),vec3(2.19,2.83,3.52),smoothstep(.374,.41,bed)),smoothstep(.011,.19,-d.y));
	}
	ALBEDO=sky*1.027;
}