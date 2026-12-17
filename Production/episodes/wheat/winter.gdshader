shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float grain(vec2 a){return fract(sin(dot(floor(a),vec2(21.81374,47.512)))*31114.24);}
float ridge(float a){return 1.0-abs(fract(a)*2.-1.);}
float th(float x,float end){return smoothstep(end-.001,end+.001,x);}
void fragment(){
	vec3 dir=normalize(world-CAMERA_POSITION_WORLD);
	vec2 p=vec2(atan(dir.x,-dir.z),asin(clamp(dir.y,-1.,1.)));
	float t=TIME*.062;
	// Long curtains of jade, cut into the upper sky like layers of celluloid.
	float light=.19+.088*sin(p.x*2.77+t)+.06*sin(p.x*5.67-t*.543);
	float k=max(.001,p.y-light);
	float strength=th(p.y,light)*exp(-8.71*k);
	float shafts=pow(abs(cos(3.13*p.x+.11*sin(p.y*2.14+t))),2.4);
	float fold=.717+.172*sin(63.*p.x+t+p.y*11.)+.084*sin(p.x*216.+t*.7);
	vec3 ink=mix(vec3(.276,.344,.713),vec3(.023,.058,.247),smoothstep(-.25,.163,p.y));
	ink=mix(ink,vec3(.003,.013,.086),smoothstep(-.363,.49,p.y));
	ink+=strength*fold*(.46+.54*shafts)*vec3(.106,.878,.736);
	ink+=.62*exp(-11.*abs(p.y-light-.011))*vec3(.072,.273,.364);
	vec2 q=p*vec2(68.,68.);
	float blink=grain(q);
	ink+=vec3(1.251,1.017,.739)*(1.-smoothstep(.011,.071,length(fract(q)-.5)))*th(blink,.927)*(.69+.27*sin(TIME*.91+blink*713.));
	float moon=length(p-vec2(.22,.089));
	ink+=vec3(.63,.552,.37)*exp(-moon*14.16);
	ink=mix(ink,vec3(2.016,1.46,.713),1.-smoothstep(.057,.058,moon));
	for(int l=0;l<4;l++){
		float rank=float(l);
		float x=p.x+rank*.694;
		float high=.041-.071*rank+.136*(ridge(x*2.521)-.54)+.092*(ridge(x*6.812)-.49)+.019*ridge(x*16.838);
		float outline=.56*ridge(14.979*x)+.33*ridge(6.94*x);
		vec3 dark=mix(vec3(.129,.152,.344),vec3(.021,.034,.125),rank*.291);
		vec3 rock=mix(vec3(.195,.239,.417),vec3(.036,.062,.191),rank*.283);
		vec3 snowy=mix(vec3(.711,.688,.881),vec3(.261,.369,.61),rank*.309);
		float m=sin((high-p.y)*1.737+x*86.62)+.6*cos(46.19*x+rank);
		vec3 tint=mix(rock,dark,th(m,.082));
		float tip=1.-th(high-p.y,.002+.043*outline+.011*ridge(64.41*x));
		tint=mix(tint,snowy,tip*(.797+.186*th(m,.08)));
		ink=mix(ink,tint,1.-th(p.y,high));
	}
	ALBEDO=ink;
}
