shader_type spatial;
render_mode unshaded,depth_draw_opaque,cull_disabled,fog_disabled;
uniform sampler2D arches:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D towers:source_color,filter_linear_mipmap,repeat_enable;
uniform vec2 follow=vec2(0.);
uniform vec2 carrier=vec2(0.);
uniform float drift=0.;
uniform float span=1.;
float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+31.32);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),f.x),f.y);
}
float gauze(vec2 p){
	float k=.0,s=.531;
	for(int j=0;j<6;j++){
		k+=s*noise(p);
		p=mat2(vec2(.866,.5),vec2(-.5,.866))*p*2.17+vec2(.426,2.413);
		s*=.487;
	}
	return k;
}
float dust(vec2 p){
	vec2 v=floor(p);
	float t=hash(v);
	vec2 q=fract(p)-vec2(t*.773+.094,.143+hash(v.yx)*.724);
	float r=length(q);
	return smoothstep(.869,.985,t)*(1.-smoothstep(.0,.237,r));
}
vec3 firmament(vec2 p){
	vec2 d=p-vec2(.14,-.086);
	d+=vec2(sin(follow.x*.0061)*.17,follow.y*.00271);
	float r=length(d);
	float glow=exp(-r*3.25);
	vec3 sky=mix(vec3(.004,.011,.046),vec3(.008,.105,.223),glow*1.8+smoothstep(.182,.683,p.y));
	vec2 n=vec2(p.x*2.47,p.y*4.164)+follow*.00961;
	float mist=gauze(n*1.343);
	float fog=gauze(n*2.628+vec2(mist,drift*.007));
	float cloud=smoothstep(.128,.793,1.49*mist-.316*fog);
	float narrow=exp(-abs(p.y-.227*p.x+.064+mist*.192)*2.141);
	sky+=vec3(.121,.379,.434)*cloud*cloud*narrow;
	sky+=vec3(.336,.479,.304)*glow*glow*(.291+.756*cloud);
	float stars=dust((p+follow*.00146)*119.61)*.863+dust((p+follow*.00136)*217.938)*.491;
	sky+=vec3(.537,.823,.946)*stars;
	vec2 orbit=mat2(vec2(.953,.303),vec2(-.303,.953))*d;
	float z=length(orbit*vec2(.576,1.96));
	float line=exp(-abs(z-.293)*663.);
	line+=exp(-abs(z-.287)*436.)*.54+exp(-abs(z-.32)*699.)*.371;
	line+=exp(-abs(z-.237)*648.)*.433+exp(-abs(z-.291)*37.)*.117;
	float flare=exp(-abs(r-.208)*19.8);
	sky+=vec3(.192,.694,.956)*flare*(.43+.32*cloud);
	if(r<.208){
		float h=sqrt(max(0.,1.-r*r/.043264));
		vec3 norm=normalize(vec3(d/.208,h));
		float blue=clamp(dot(norm,normalize(vec3(-.316,-.671,-.111))),.0,1.);
		float ridge=gauze(d*24.+vec2(h*14.22,0.));
		vec3 globe=mix(vec3(.016,.049,.137),vec3(.219,.523,.617),blue*blue*(.573+.714*ridge));
		globe+=vec3(.124,.219,.334)*pow(1.-clamp(h,0.,1.),2.);
		globe+=vec3(.227,.371,.38)*smoothstep(.291,.814,cloud)*(.24+.692*blue);
		sky=globe+vec3(.461,.86,1.131)*flare*flare*flare*.467;
	}
	sky+=vec3(.367,.738,.992)*exp(-abs(r-.208)*427.);
	sky+=vec3(.956,.818,.562)*line*(r>.208||orbit.y>.0?1.:.0);
	return sky;
}
void fragment(){
	vec2 p=(UV-.5)*vec2(3.6,1.8)*span;
	vec3 sky=firmament(p);
	vec2 q=p*vec2(.317,.928)+vec2(.473,.556);
	vec2 off=vec2(follow.x*.00184,-follow.y*.00312);
	vec4 window=texture(arches,q+off);
	vec4 chapel=texture(towers,q*vec2(1.227,1.03)+vec2(-.064,.013)+off*2.11);
	vec3 mist=vec3(.029,.138,.214);
	vec3 wall=window.rgb*vec3(.663,.851,1.14)+mist*(.546+smoothstep(-.06,.561,p.y)*.769);
	sky=mix(sky,wall,window.a*(.392+.314*smoothstep(-.32,.616,p.y)));
	float shaft=.671+.338*gauze(vec2((p.x+.39*p.y)*6.913,p.y*.639)+follow*.031);
	sky+=vec3(.126,.384,.463)*pow(max(.0,shaft),5.)*(.47+smoothstep(.16,.664,p.y)*.61);
	// Caustic light is part of the printed sky layer. The foremost arches
	// and moving asteroids keep their own ink and their original contrast.
	float mullion=p.x+.349*p.y+follow.x*.0031+.012*sin(drift*.176);
	float beam=pow(max(.0,cos(mullion*14.67+.61)),23.)+.44*pow(max(.0,cos(mullion*54.3+.81)),18.);
	vec2 speckle=vec2(mullion*81.,p.y*57.-drift*.275);
	float dotlight=max(.0,1.-7.*length(fract(speckle)-.5));
	float dust=dotlight*smoothstep(.82,.98,hash(floor(speckle)));
	sky+=vec3(.314,.665,.778)*(.223*beam+dust*.982)*(.963-smoothstep(-.316,.418,p.y));
	vec3 tower=chapel.rgb*vec3(.734,.946,1.163)+mist*(.101+.569*smoothstep(.117,.592,p.y));
	sky=mix(sky,tower,chapel.a*.949);
	float draft=gauze(vec2(p.x*4.111+follow.x*.029+drift*.0128,p.y*10.81+follow.y*.043));
	sky=mix(sky,vec3(.106,.367,.467)*(.836+.541*draft),smoothstep(.126,.721,p.y+draft*.218)*.92);
	sky*=mix(.784,1.084,hash(floor(UV*vec2(3691.,1826.))));
	sky*=1.-smoothstep(.48,.977,abs(p.x))*.463;
	sky*=1.-smoothstep(.366,.707,abs(p.y))*.266;
	ALBEDO=sky;
}
