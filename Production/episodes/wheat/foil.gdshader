shader_type canvas_item;
render_mode unshaded;

uniform bool album=false;
uniform vec2 extent=vec2(245.,58.);
uniform float flash=-.32;
uniform float strength=.0;
uniform vec4 ink:source_color=vec4(.11,.149,.21,1.);
uniform sampler2D weft:source_color,repeat_enable,filter_linear_mipmap;

float paper(vec2 uv) {
	vec3 t=texture(weft,uv).rgb;
	return dot(t,vec3(.27,.61,.12));
}
float stroke(float d,float w) {return 1.-smoothstep(w-.58,w+.58,abs(d));}
float panel(vec2 p,vec2 dim,float c) {
	vec2 a=abs(p)-dim;
	return max(max(a.x,a.y),a.x+a.y+c);
}
void fragment() {
	vec2 d=(UV-.5)*extent;
	vec2 dims=extent*.5;
	float grain=paper(d/188.);
	float glint=exp(-abs(UV.x+UV.y*.14-flash)*29.);
	vec3 brass=mix(vec3(.411,.211,.062),vec3(.957,.736,.336),.57+.393*sin(d.y*.76+grain*.57));
	brass+=vec3(1.,.96,.59)*glint*.96;
	vec3 col=ink.rgb;
	float a=0.;
	if(album) {
		vec2 leaf=vec2(.0,7.);
		float rim=panel(d,dims-vec2(6.,7.),17.);
		float case0=panel(d,dims-vec2(16.,17.),10.);
		vec2 page=vec2(abs(d.x)-dims.x*.466,d.y+3.);
		float top=panel(page,vec2(dims.x*.465,dims.y-37.),8.);
		float emboss=stroke(case0,1.86)+stroke(case0+4.4,.69);
		float spine=exp(-abs(d.x)*.034);
		float lines=.012*cos(d.y*1.34+grain*1.3);
		col=mix(vec3(.053,.039,.041),vec3(.177,.065,.029),smoothstep(-6.,.5,-rim));
		col*=.81+.4*grain;
		col=mix(col,brass,clamp(emboss,0.,1.));
		vec3 tone=mix(vec3(.786,.548,.273),vec3(.98,.874,.659),smoothstep(-2.,.96,-top));
		tone*=.942+grain*.101+lines;
		tone+=vec3(.047,.028,.017)*glint;
		float seams=min(1.,stroke(top-3.44,1.)+stroke(top-6.42,.7));
		col=mix(col,vec3(.554,.37,.19),seams);
		col=mix(col,tone,1.-smoothstep(-.28,.94,top));
		float inner=panel(page,vec2(dims.x*.446,dims.y-58.),10.);
		col=mix(col,brass,.71*stroke(inner,.84));
		col=mix(col,col*vec3(.49,.36,.23),spine*.76);
		col+=vec3(.061,.056,.031)*exp(-abs(abs(d.x)-43.)*.043);
		a=1.-smoothstep(-.5,.68,rim);
	} else {
		float cut=panel(d,dims-vec2(3.),9.6);
		float edge=panel(d,dims-vec2(6.),7.);
		float fold=panel(d,dims-vec2(8.44),5.);
		float hole=length(vec2(mod(d.x+5.3,11.3)-5.65,abs(d.y)-dims.y+6.71));
		float spool=length(d+vec2(dims.x-29.,.0));
		float light=(1.-smoothstep(6.,17.,spool))*(.683+.121*cos(TIME*5.));
		col*=.76+grain*.386;
		col+=vec3(.203,.101,.026)*exp(-abs(edge)*.22);
		col=mix(col,brass,stroke(edge,1.15));
		col=mix(col,brass*.81,stroke(fold,.48));
		col=mix(col,brass,stroke(spool-11.,1.92)+stroke(spool-6.31,.81));
		col+=vec3(.811,.469,.159)*(glint*.32+light*strength);
		a=(1.-smoothstep(-.5,.58,cut))*.968;
		a*=smoothstep(.66,1.48,hole);
	}
	COLOR=vec4(col,a)*COLOR;
}
