shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float coverage[36];
uniform float direction = 1.;
uniform float cursor = 0.;
uniform float reach = 0.;
uniform float finish = 0.;
uniform bool rise = false;
uniform bool writing = false;
uniform vec2 tip = vec2(-1.,-1.);

float random2(vec2 p) {
	vec3 k=fract(vec3(p.xyx)*vec3(.139,.131,.111));
	k+=dot(k,k.yzx+26.241);
	return fract((k.x+k.y)*k.z);
}
float path(float t) {
	return rise?.58*(t-.5):sin(3.141593*t)*.16-.095;
}
float ink(float d,float width){
	float antialias=clamp(fwidth(d)*.64,.0012,.026);
	return 1.-smoothstep(width-antialias,width+antialias,abs(d));
}
float marker(float distance_from_tip,float phase) {
	return (1.-smoothstep(.0,.02,distance_from_tip))*(.6+.4*sin(phase));
}
void fragment(){
	vec2 pos=vec2(UV.x-.5,.5-UV.y);
	vec2 p=vec2(direction*pos.x,pos.y);
	float t=p.x/.85+.5;
	float u=clamp(t,0.,.99998);
	float dy=p.y-path(u);
	float grain=random2(floor(pos*vec2(420.,264.)));
	float soft=random2(floor(pos*vec2(201.,86.)));
	float width=clamp(fwidth(UV.y)*66.,0.,1.);
	float powder=(1.-width)*(.47*grain+.53*soft-.5);
	vec3 c=mix(vec3(.014,.043,.048),vec3(.021,.082,.081),clamp(.62-.55*UV.y+.27*p.x,0.,1.));
	c*=1.-.25*pow(length(pos)*1.4,3.);
	c*=1.+.108*powder;
	vec2 graph=abs(fract(p*vec2(16.,10.)+.5)-.5);
	float grid=1.-smoothstep(.005,.05+width*.03,min(graph.x,graph.y));
	c+=vec3(.015,.032,.024)*grid*(1.-width*.7);
	float painted=coverage[int(u*36.)];
	float card=step(.0,t)*step(t,1.);
	float beam=ink(dy+.115,.008);
	float truss=ink(fract(u*12.+.5)-.5,.048)*step(-.115,dy)*step(dy,.0);
	if(rise){
		float stair=path(floor(u*10.)*.1)-.051;
		beam=ink(p.y-stair,.008);
		truss=ink(fract(u*10.+.5)-.5,.045)*step(stair-.062,p.y)*step(p.y,stair);
	} else {
		float y=abs(fract(u*6.)-.5)*.23;
		beam=max(beam,ink(dy+y,.007));
	}
	vec3 chalk=mix(vec3(1.,.75,.34),vec3(.30,1.18,.84),finish);
	vec3 mint=vec3(.22,.93,.76);
	float sketched=max(truss,beam)*card;
	c=mix(c,mint,sketched*(.22+.66*painted+.079*reach));
	// Book-matched terminal piers. Empty stretches are visibly open.
	for(int n=0;n<2;n++){
		float side=(float(n)-.5)*2.;
		vec2 v=p-vec2(.425*side,path(float(n)));
		float pier=ink(v.x,.007)*step(v.y,-.022)*step(-.215,v.y);
		pier=max(pier,ink(v.y+.214,.006)*step(abs(v.x),.041));
		c=mix(c,mint,.59*pier);
		float d=length(v*vec2(1.6,1.));
		c=mix(c,vec3(.018,.038,.057),1.-smoothstep(.064,.075,d));
		c+=chalk*(ink(d-.057,.009)+ink(d,.016));
	}
	float broken=1.-smoothstep(.284,.369,abs(fract(u*18.-.5)-.5));
	float drawn=mix(broken,1.,painted);
	float mask=step(.029,u)*step(u,.971);
	float rough=dy+.019*powder;
	float stripe=ink(rough,.013+.006*painted+.004*reach);
	float sparkle=exp(-pow(abs(u-cursor)*14.,2.))*(1.-finish)*(1.-painted);
	vec3 hue=mix(chalk,mint,painted);
	c+=drawn*mask*hue*(stripe*(.92+.38*reach)+.14*ink(dy,.029));
	c+=mask*hue*ink(dy,.041)*sparkle*(.61+.14*reach);
	c+=mask*hue*step(.41,powder)*ink(dy,.064)*.42*painted;
	float dot_tip=length((pos-tip)*vec2(1.6,1.));
	if(writing){
		c+=vec3(1.42,.89,.41)*exp(-dot_tip*46.);
		c+=vec3(.22,.91,.74)*step(.267,powder)*ink(dot_tip,.08);
	}
	ALBEDO=c;
}
