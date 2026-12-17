shader_type spatial;
stencil_mode write, compare_always, 7;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform sampler2D profile:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D foil_tone:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D foil_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D foil_rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 alignment;
uniform vec4 dye:source_color;
uniform int crest;
uniform float sheen;
varying vec2 stamp;
varying mat3 basis;
void vertex() {
	stamp=VERTEX.xy;
	basis=mat3(normalize(MODELVIEW_MATRIX[0].xyz),normalize(MODELVIEW_MATRIX[1].xyz),normalize(MODELVIEW_MATRIX[2].xyz));
}
float linework(float dist,float halfwidth,float aa){
	return 1.-smoothstep(halfwidth-aa,halfwidth+aa,abs(dist));
}
float softbox(vec2 p,vec2 b,float r){
	vec2 d=abs(p)-b+r;
	return min(max(d.x,d.y),.0)+length(max(d,vec2(.0)))-r;
}
float segment(vec2 p,vec2 a,vec2 b){
	vec2 delta=b-a;
	return length(p-a-delta*clamp(dot(p-a,delta)/dot(delta,delta),0.,1.));
}
float emblem(vec2 q,float aa){
	float radius=length(q);
	float signet=.0;
	if(crest==0){
		// Wreath and crescent.
		signet=(1.-smoothstep(.47-aa,.47+aa,radius))*smoothstep(.39-aa,.39+aa,length(q-vec2(.187,.162)));
		vec2 p=vec2(abs(q.x),q.y);
		for(int j=0;j<6;j++){
			float a=.371+float(j)*.344;
			vec2 ray=vec2(sin(a),-cos(a));
			vec2 axis=vec2(-ray.y,ray.x);
			vec2 d=p-ray*.75;
			vec2 u=vec2(dot(d,ray*.528+axis*.849)/.18,dot(d,ray*.849-axis*.528)/.077);
			signet=max(signet,1.-smoothstep(1.-aa*6.,1.+aa*6.,length(u)));
		}
	}else if(crest==1){
		// A five-pointed crown and the hand-engraved jewelled band.
		vec2 p=vec2(abs(q.x),q.y);
		float edge=max(max(.724-2.66*p.x,.55-2.07*abs(p.x-.395)),.67-2.54*abs(p.x-.857));
		float cap=max(p.y-edge,max(p.x-.707-.215*p.y,-p.y-.322));
		signet=max(1.-smoothstep(-aa,aa,cap),linework(segment(p,vec2(.0,-.54),vec2(.586,-.54)),.072,aa));
		signet*=smoothstep(.107-aa,.107+aa,abs(q.x)+abs(q.y+.069));
	}else{
		// Tilted navigation orbit and a four-pointed star.
		vec2 n=mat2(vec2(.905,-.425),vec2(.425,.905))*q;
		float orbit=length(n*vec2(1.,2.48));
		float star=abs(q.x)*.851+abs(q.y)*.618+abs(q.x*q.y)*4.;
		signet=max(linework(orbit-.89,.069,aa*1.4),1.-smoothstep(.451-aa,.451+aa,star));
		signet=max(signet,1.-smoothstep(.124-aa,.124+aa,length(n-vec2(.774,.158))));
	}
	return signet;
}
void fragment(){
	// Units in millimetres. The eye and original aspect ratio of each
	// unaltered portrait are matched to the enamel inset.
	vec2 p=stamp*1000.;
	float aa=clamp(.582*length(fwidth(p)),.12,4.1);
	vec2 scan=stamp*3.1;
	float patina=texture(foil_tone,scan).g;
	float wear=texture(foil_rough,scan).r;
	vec2 n=texture(foil_normal,scan).rg-.5;
	float border=softbox(p,vec2(78.4,119.4),11.);
	float gild=max(linework(border+4.5,2.16,aa),linework(border+9.,.716,aa));
	vec2 center=p-vec2(.0,22.);
	float circle=length(center);
	float theta=atan(center.y,center.x+.00001);
	float knurl=sin(87.*theta+sin(13.*theta));
	float foil=max(linework(circle-55.,2.,aa),linework(circle-60.-knurl*1.28,.8,aa));
	gild=max(gild,foil);
	float gem=emblem((p-vec2(.0,-73.))/27.,aa/27.);
	gild=max(gild,gem);
	vec2 feet=vec2(abs(p.x),p.y);
	float trace=abs(feet.y+73.)+abs(feet.x-49.)*.183;
	gild=max(gild,linework(trace,2.4,aa)*smoothstep(31.,36.,feet.x)*(1.-smoothstep(62.,68.,feet.x)));
	float inset=1.-smoothstep(52.-aa,52.+aa,circle);
	vec2 uv=(alignment.xy+vec2(center.x,-center.y-1.)*alignment.z/73.)/vec2(1344.,1792.);
	vec4 ink=texture(profile,uv);
	float scroll=sin(.536*p.y+sin(.233*p.x+sin(.044*p.y))*.754);
	vec3 card=dye.rgb*(.763+scroll*.11+patina*.316);
	vec3 brass=vec3(.92,.584,.198)*(.641+patina*.754);
	vec3 paper=vec3(.936,.793,.564)-vec3(.151,.13,.06)*smoothstep(38.,56.,circle);
	vec3 photo=mix(paper,ink.rgb,ink.a);
	vec3 ground=mix(card,photo,inset);
	float spark=smoothstep(.51,.97,sheen)*linework(dot(p,vec2(.93,.29))+129.-sheen*201.,11.,8.);
	ALBEDO=mix(ground*(1.-.38*inset),brass,gild);
	METALLIC=gild*.828;
	ROUGHNESS=clamp(.26+wear*.38-gild*.165,.24,.78);
	AO=.93-.178*linework(border+8.,2.,aa);
	NORMAL=normalize(NORMAL+(basis[0]*n.x+basis[1]*n.y)*(.39*gild+.033));
	EMISSION=photo*inset*.113+brass*gild*(.157+.36*spark);
}

