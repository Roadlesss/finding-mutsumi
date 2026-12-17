shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, fog_disabled;
uniform float phase=0.0;
float hash(vec3 r){
	r=fract(r*.1031);
	r+=dot(r,r.zyx+33.283);
	return fract((r.x+r.y)*r.z);
}
float layer(vec3 p){
	vec3 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	float a=mix(hash(i),hash(i+vec3(1,0,0)),f.x);
	float b=mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x);
	float c=mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x);
	float d=mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x);
	return mix(mix(a,b,f.y),mix(c,d,f.y),f.z);
}
float ridge(vec3 p){
	float v=0.;
	float gain=.55;
	for(int i=0;i<4;i++){
		v+=gain*layer(p);
		gain*=.49;
		p=p.yzx*2.13+vec3(5.21,-.53,1.143);
	}
	return v;
}
float narrow(float radius,float axis,float gap){
	return 1.-smoothstep(gap*.32,gap,abs(radius-axis));
}
void fragment(){
	vec2 p=vec2(6.12,-4.42)*(UV-.5);
	vec2 offset=vec2(.972,-.2346);
	vec2 ring=vec2(dot(p,offset),dot(p,vec2(-offset.y,offset.x)));
	float d=length(p);
	float s=1.-smoothstep(.994,1.003,d);
	float z=sqrt(max(.0,1.-d*d));
	vec3 n=vec3(p,z);
	vec3 sun=normalize(vec3(-.84,.39,-.526));
	float lit=dot(n,sun);
	float wing=max(.0,dot(normalize(vec3(p,.005)),sun));
	float rim=exp(-38.*abs(d-1.));
	vec3 color=mix(vec3(.013,.025,.048),vec3(.054,.305,.591),.32+.44*p.y);
	float a=max(s,exp(-8.1*abs(d-1.))*(.34+.62*wing));
	if(d<1.009){
		vec3 rock=n*4.671+vec3(phase,.0,.0);
		float stone=ridge(rock);
		float quartz=ridge(rock*5.4+stone);
		float vein=ridge(rock*.713+vec3(stone*.45,quartz*.415,.0));
		float cracks=max(narrow(vein,.489,.011),.69*narrow(stone,.447,.013));
		float vent=1.-smoothstep(.083,.149,abs(vein-.5));
		float flank=smoothstep(-.084,.126,lit+quartz*.171-.098);
		float pocket=smoothstep(.386,.592,stone);
		vec3 shelf=mix(vec3(.124,.321,.521),vec3(.765,.684,.755),quartz*.712+pocket*.34);
		vec3 shade=mix(vec3(.005,.013,.046),vec3(.039,.084,.181),stone*.585+quartz*.529);
		color=mix(shade,shelf*(.61+lit*.991),flank);
		color+=vec3(1.493,.472,.119)*(cracks*(.454+.64*pocket)*vent+.081*vent*stone);
		color+=vec3(.137,.368,.695)*pow(max(.0,1.-z),2.8);
		color*=.663+.437*quartz;
	}
	color+=vec3(.481,.681,.966)*rim*(.37+3.12*wing*wing);
	ring.y*=3.841;
	float r=length(ring);
	if(r>1.106 && r<2.635 && (d>.996||ring.y<.0)){
		float angle=atan(ring.y,ring.x)+phase;
		float arc=sin(angle*5.892+r*.476)+.731*cos(angle*11.434-r);
		float split=smoothstep(-1.138,-.541,arc);
		float wear=hash(vec3(floor(r*154.),.0,.0));
		float braid=narrow(r,1.419,.174)+narrow(r,1.817,.216)+.67*narrow(r,2.266,.124);
		float fine=narrow(r,1.243,.026)+narrow(r,1.643,.012)+narrow(r,2.024,.024)+narrow(r,2.438,.024)+narrow(r,2.515,.008);
		float glow=(braid*(.71+.511*wear)+fine)*split;
		float mote=hash(vec3(floor(r*59.),floor(angle*341.),.0));
		glow+=smoothstep(.944,1.,mote)*(.45+.64*split);
		vec3 light=mix(vec3(.218,.492,.915),vec3(1.742,.896,.432),smoothstep(.0,.92,sin(r*3.929)));
		float umbra=smoothstep(.12,.73,abs(ring.y+ring.x*.26))+step(ring.x,.0);
		color=mix(color,light*(.455+wear*.646+fine*.53)*min(1.,.165+umbra),min(1.,glow));
		a=max(a,glow);
	}
	ALBEDO=max(vec3(.0),color);
	ALPHA=clamp(a,.0,1.);
}
