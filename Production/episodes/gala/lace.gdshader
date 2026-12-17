shader_type canvas_item;
render_mode unshaded;
uniform float roll;
uniform float weight;
uniform float extent;
uniform float drive;
float line(float p,float w){
	return 1.-smoothstep(w,w+max(fwidth(p),.008),abs(p));
}
void fragment(){
	vec2 p=abs(UV-.5)*vec2(extent,1.);
	float edge=extent*.5-p.x;
	float trans=smoothstep(.173,.894,edge);
	float wings=smoothstep(.0,.66,edge);
	float field=(1.-smoothstep(.276,.339,p.y))*trans;
	float margin=.363-.081*max(.0,.78-edge);
	float bar=line(p.y-margin,.0027)*smoothstep(.391,.812,edge);
	float spine=line(p.y-.286,.0011)*smoothstep(.71,1.32,edge);
	float gild=line(p.y-.399*abs(edge-.47),.004)*(1.-smoothstep(.0,.613,abs(edge-.473)));
	float film=exp(-18.*abs(UV.x-roll+UV.y*.071));
	float ruby=.47+.19*cos(UV.x*7.28);
	vec3 glass=mix(vec3(.113,.031,.122),vec3(.357,.026,.153),ruby);
	float trim=max(bar,max(.381*spine,gild));
	if(drive>.5){
		trim=bar*step(.5,UV.y)*.827;
		field*=.426;
	}
	vec3 lustre=mix(vec3(1.,.802,.473),vec3(.623,.962,1.),film);
	vec3 ink=mix(glass,lustre,trim);
	ink+=vec3(.097,.224,.284)*film;
	float pulse=smoothstep(-.117,.171,roll+.339-UV.x);
	COLOR=vec4(ink,weight*max(field*.898,trim*.923)*pulse);
}
