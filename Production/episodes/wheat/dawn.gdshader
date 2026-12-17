shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never;
// A long lens sunrise, with thin anvils moving in front of two cloud banks.
// The sun also steers the reflection on the channel below.
uniform vec3 sun = vec3(.218,.134,-1.);
uniform float daylight=1.;
uniform vec3 night:source_color=vec3(.15,.21,.41);
uniform float space=0.;
uniform float ink=0.;
uniform float train=0.;
varying vec3 world;
float hash(vec2 p){
	vec3 q=fract(p.xyx*.11321);
	q+=dot(q,q.yzx+31.76);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 a=floor(p);
	vec2 f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+1.),f.x),f.y);
}
float fbm(vec2 p){
	return noise(p)*.54+noise(p*2.04+13.)*.268+noise(p*4.71+15.23)*.126+noise(p*9.11)*.062;
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 d=normalize(world-CAMERA_POSITION_WORLD);
	vec2 p=vec2(atan(d.x,-d.z),asin(clamp(d.y,-1.,1.)));
	float r=length(d-normalize(sun));
	float t=TIME*.002;
	float low=1.-smoothstep(-.18,.042,p.y);
	vec3 salmon=mix(vec3(1.41,.36,.21),vec3(1.47,.536,.251),daylight);
	vec3 blue=mix(vec3(.112,.136,.39),vec3(.091,.372,.706),daylight);
	vec3 sky=mix(salmon,mix(blue,vec3(.214,.683,.977),daylight*.4),smoothstep(.038,.209,p.y));
	sky=mix(sky,vec3(.028,.127,.367),smoothstep(.193,.864,p.y));
	sky=mix(sky,blue,low*.81);
	sky=mix(night*.43,sky,.18+.82*daylight);
	vec3 fringe=vec3(1.,.44,.132)*exp(-6.21*r)*(.931+daylight*.86);
	sky+=fringe+vec3(.736,.291,.103)*exp(-18.*abs(p.y-.066))*daylight;
	float disc=1.-smoothstep(.034,.0349,r);
	sky=mix(sky,vec3(6.7,4.87,2.17),disc*smoothstep(.04,.81,daylight));
	sky+=vec3(.224,.134,.084)*max(0.,sin(68.*atan(d.x-sun.x,d.y-sun.y)+t))*.083*exp(-4.*r);
	float clouds=.0;
	for(int i=0;i<3;i++){
		float a=float(i);
		float y=p.y-.056-.123*a-.008*sin(p.x*19.+a);
		vec2 uv=vec2(p.x*(4.2-a*.823)+t*(3.42+a)+a*8.3,y*(21.-a*4.23));
		float v=fbm(uv)+.144*noise(uv*vec2(.6,.2)+2.);
		float alpha=v-smoothstep(-.026,.13+a*.028,abs(y-.029*a))*.34;
		float band=smoothstep(.491,.568,alpha)*smoothstep(-.045,.015,y);
		vec3 under=mix(vec3(.62,.19,.174),vec3(.832,.447,.46),daylight);
		vec3 top=mix(vec3(1.43,.63,.341),vec3(1.72,1.18,.787),daylight);
		vec3 body=mix(under,top,smoothstep(.39,.81,v)*.69+.28);
		body=mix(body,vec3(2.03,1.224,.786),1.-smoothstep(.52,.62,alpha));
		body+=fringe*.594;
		sky=mix(sky,body*(.31+.69*daylight),band*(.83-.15*a)*smoothstep(.035,.147,r));
		clouds=max(clouds,band);
	}
	float twinkle=pow(hash(floor(p*467.)),67.)*pow(max(0.,1.-2.*length(fract(p*467.)-.5)),1.32);
	sky+=vec3(1.37,1.68,2.11)*twinkle*max(space,1.-daylight)*(1.-clouds)*smoothstep(.04,.34,p.y);
	float veil=pow(max(0.,1.-1.74*abs(p.y+.561*p.x-.176)),2.)*fbm(5.*p+TIME*.004);
	vec3 galaxy=vec3(.007,.005,.034)+mix(vec3(.024,.431,.872),vec3(.638,.102,.347),fbm(3.27*p))*veil*.693;
	float point=pow(hash(floor(p*113.)),101.)*pow(max(0.,1.-2.*length(fract(p*113.)-.5)),4.12);
	galaxy+=vec3(.8,1.41,2.)*(twinkle*.947+point*5.83);
	sky=mix(sky,galaxy,max(space,train*.732));
	sky=mix(sky,vec3(.124,.008,.019)+vec3(.17,.012,.016)*veil,ink);
	ALBEDO=sky;
}
