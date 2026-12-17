shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2DArray develop : source_color, filter_linear_mipmap, repeat_disable;
uniform bool wet=false;
uniform float time=0.;
uniform vec4 spec=vec4(1.055,.673,1.208,1.251);
uniform float first=-39.418;
varying vec3 location;
float height_at(float r,float x){
	return 3.876+.317*sin(r*1.77+.41)+.031*x*x;
}
float wave(float r,float x){
	return .114*sin(1.169*time+.831*x+r*.532)+.066*cos(6.916*x+r*3.187);
}
void vertex(){
	if(!wet)VERTEX.z+=UV.y*UV.y*wave(UV2.x,VERTEX.x);
	location=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
vec4 negative(vec2 at,vec2 label,float lod){
	vec2 q=abs(at-.5);
	float line=step(.455,q.y);
	float cut=step(.353,abs(fract(at.x*16.)-.5));
	float punch=line*(1.-cut)*step(q.y,.489);
	float image=1.-max(smoothstep(.46,.477,q.x),smoothstep(.398,.413,q.y));
	float reel=mod(7.*label.x+3.*label.y,10.);
	vec2 src=clamp((at-.5)*vec2(1.06,1.227)+.5,.002,.998);
	vec3 photo=textureLod(develop,vec3(src,reel),lod).rgb;
	float ink=clamp(dot(photo,vec3(.233,.631,.136)),.0,1.);
	float glow=.48+.49*cos(label.x*.79+label.y*.56+1.659);
	float value=pow(max(.0,1.-sqrt(ink)),1.437);
	vec3 amber=vec3(.616,.043,.024)*(.27+value*.975)+vec3(.339,.172,.123)*pow(value,3.1);
	vec3 blood=vec3(1.351,.019,.018)*(.163+value*.829);
	vec3 tint=mix(amber,blood,glow);
	float side=step(.447,q.x)*step(q.x,.45);
	tint=mix(vec3(.134,.009,.005),tint,image);
	tint+=vec3(.496,.132,.019)*side;
	return vec4(tint,1.-punch);
}
float speck(vec2 p){
	vec3 h=fract(p.xyx*vec3(.129,.513,.0819));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float noise_at(vec2 p){
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 g=floor(p);
	return mix(mix(speck(g),speck(g+vec2(1.,.0)),f.x),mix(speck(g+vec2(.0,1.)),speck(g+vec2(1.,1.)),f.x),f.y);
}
void fragment(){
	if(!wet){
		vec4 page=negative(UV,round(UV2),.0);
		ALBEDO=page.rgb*(.791+.154*sin(UV2.x*2.311+UV2.y*.643));
		ALPHA=.967*page.a;
	}else{
		vec2 coord=location.xz;
		float rim=(.5-max(abs(UV.y-.5),abs(UV.x-.5)))*4.;
		float outline=noise_at(coord*vec2(1.71,.55))*.641+.242*noise_at(coord*3.51)+.117*noise_at(coord*27.);
		float extent=smoothstep(.246,.333,outline+.155*smoothstep(.15,.54,dot(UV-.5,UV-.5)))*smoothstep(.12,.286,rim-.23*outline);
		if(extent<.002)discard;
		vec3 d=normalize(location-CAMERA_POSITION_WORLD);
		d.y=-d.y;
		vec2 pit=fract(coord*.54+.39)-.5;
		float raindrop=speck(floor(coord*.54+.39));
		float t=fract(time*.342+raindrop);
		float ripple=sin((length(pit)-t*.478)*114.)*exp(-42.*abs(length(pit)-t*.478))*(1.-t);
		d.x+=.0017*sin(coord.y*94.+time*.346)+.016*ripple;
		d.y+=.0027*sin(coord.y*86.-time*1.716)+.018*ripple+.0024*cos(coord.x*33.+time*.619);
		vec3 reflection=vec3(.036,.001,.003);
		float found=.0;
		for(int j=0;j<10;j++){
			if(abs(d.z)<.031)break;
			float row=d.z<.0?float(j):float(9-j);
			float depth=(first-row*spec.w-location.z)/d.z;
			if(depth<.0)continue;
			vec2 point=location.xy+d.xy*depth;
			if(point.y>5.327)break;
			if(point.y<2.668)continue;
			float slot=round(point.x/spec.z+4.5);
			if(slot<.0||slot>9.)continue;
			float h=(height_at(row,point.x)-point.y)/spec.y;
			depth+=h*h*wave(row,point.x)/d.z;
			point=location.xy+d.xy*depth;
			vec2 at=vec2(.5+(point.x-(slot-4.5)*spec.z)/spec.x,(height_at(row,point.x)-point.y)/spec.y);
			if(max(abs(at.x-.5),abs(at.y-.5))<.5){
				vec4 page=negative(at,vec2(row,slot),1.68);
				reflection=mix(reflection,page.rgb,page.a);
				found=page.a;
				if(found>.65)break;
			}
		}
		float wash=sin(coord.y*2.42+coord.x*.48+.35*outline);
		float lampglow=pow(max(.0,wash),5.)*pow(abs(UV.x-.5)*2.,1.75);
		vec3 spill=vec3(.416,.026,.007)*(.029+.059*wash+.194*outline+lampglow)+vec3(.012,.007,.016);
		spill+=smoothstep(.442,.788,lampglow)*vec3(.376,.014,.009);
		ALBEDO=.857*reflection+spill*(1.-found*.78)+vec3(.265,.021,.012)*abs(ripple);
		ALPHA=extent*.838;
	}
}
