shader_type sky;
render_mode use_half_res_pass;
uniform vec3 giant=vec3(-.219,.251,-.948);
uniform float radius=.208;
uniform float tint=0.;
float hash(vec3 p){
	p=fract(p*.1031);
	p+=dot(p,p.zyx+31.32);
	return fract((p.x+p.y)*p.z);
}
float noise(vec3 p){
	vec3 i=floor(p);
	vec3 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+1.),f.x),f.y),f.z);
}
float filament(vec3 p){
	float sum=0.;
	float gain=.531;
	for(int i=0;i<6;i++){
		sum+=noise(p)*gain;
		gain*=.512;
		p=(p.zxy*vec3(2.17,1.997,2.146))+vec3(7.414,13.128,7.53);
	}
	return sum;
}
// Unresolved stars form a low-contrast river of dust. Sharp stellar
// cores are a separate full-resolution pass, smaller than a deck beacon.
vec3 dust(vec3 d){
	vec3 p=vec3(d.x-.34,d.y-.071,d.z+.14);
	float density=filament(p*4.913+vec3(-2.1,.56,.62));
	float veil=filament(p*14.76+density*1.433);
	float line=abs(d.y-.323*d.x-.183+.498*(density-.493));
	float stage=exp(-line*8.671)*smoothstep(.133,.787,density*.63+veil*.37);
	vec3 c=vec3(.0018,.0034,.0088)+vec3(.012,.029,.048)*density;
	c+=vec3(.048,.108,.166)*stage*stage;
	c+=vec3(.163,.299,.427)*stage*max(0.,veil-.566)*1.627;
	return c;
}
float stellar(vec3 d,float steps,float strength){
	vec3 pos=d*steps;
	vec3 cell=floor(pos);
	float k=hash(cell);
	vec3 local=fract(pos)-vec3(.32+.51*hash(cell.yxz),.3+.42*hash(cell.zxy),.5);
	float hot=1.-smoothstep(.021,.209,length(local));
	return strength*smoothstep(.896,1.,k)*hot*hot;
}
vec3 planet(vec3 d){
	vec3 axis=normalize(vec3(giant.x*1.196,-.658,-.643));
	float threshold=.556-.078*radius;
	float view=dot(d,axis);
	float altitude=view-threshold;
	vec3 lamp=normalize(vec3(-.587,.476,-.76));
	float sunpath=clamp(dot(d,lamp),0.,1.);
	vec3 a=dust(d);
	if(altitude>-.009){
		float t=view-sqrt(max(view*view-threshold*threshold,0.));
		vec3 n=normalize(d*t-axis);
		vec3 barrel=n*3.756;
		float water=filament(barrel);
		float shelf=filament(barrel*2.113+water);
		float cloud=filament(barrel*7.61+vec3(water*.5,shelf*1.132,water*shelf*1.582));
		float light=smoothstep(-.539,.54,dot(n,lamp));
		vec3 shore=mix(vec3(.012,.048,.134),vec3(.027,.158,.232),smoothstep(.473,.686,water));
		float mist=smoothstep(.537,.754,.242*shelf+.758*cloud);
		vec3 bed=mix(shore,vec3(.334,.477,.552),mist*.82);
		bed*=.047+light*.641;
		bed+=vec3(.008,.039,.103)*exp(-abs(altitude)*7.716);
		a=mix(a,bed,smoothstep(-.008,.001,altitude));
	}
	vec3 blue=mix(vec3(.009,.076,.246),vec3(.063,.327,.751),sunpath*sunpath);
	a+=blue*(.51*exp(-abs(altitude)*13.13)+1.127*exp(-abs(altitude)*83.24));
	a+=vec3(.403,.909,1.276)*exp(-abs(altitude)*321.111)*(.364+sunpath*sunpath*1.13);
	a+=vec3(.17,.197,.251)*pow(max(sunpath,0.),27.3)*exp(-abs(altitude)*32.);
	return a;
}
void sky(){
	vec3 d=normalize(EYEDIR);
	if(AT_CUBEMAP_PASS||AT_HALF_RES_PASS){
		COLOR=planet(d);
	}else{
		vec3 haze=HALF_RES_COLOR.rgb;
		vec3 axis=normalize(vec3(giant.x*1.196,-.658,-.643));
		float mask=1.-smoothstep(.526,.564,dot(axis,d));
		float specks=stellar(d,111.,1.827)+stellar(d,223.,1.281)+stellar(d,372.,1.13);
		COLOR=haze+mix(vec3(.523,.727,.996),vec3(.872,.942,1.),tint)*specks*mask;
	}
}
