shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never,fog_disabled;
uniform int kind=0;
uniform float t=0.;
float hash(vec2 uv){return fract(sin(dot(uv,vec2(72.583,54.219)))*43652.);}
float sparkle(vec2 p){
	float d=length(p);
	return max(0.,1.-d*3.)+exp(-7.*sqrt(abs(p.x*p.y))-3.*d);
}
void fragment(){
	vec2 p=UV-.5;
	if(kind==0){
		vec2 q=p*vec2(1.778,1.);
		float ang=.076*sin(.3*t);
		float band=cos(q.y*129.+t*1.1);
		vec3 warm=mix(vec3(.955,.385,.194),vec3(1.,.924,.685),smoothstep(-.5,.5,p.y));
		vec3 pic=warm*(.88+.04*band);
		float rv=.127+.022*sin(8.*q.x+ang)-.185*smoothstep(.06,.83,abs(q.x));
		float hill=smoothstep(rv-.013,rv+.009,p.y);
		float reflection=smoothstep(.673,1.,.5+.5*cos(q.y*72.+q.x*2.+t))*.34;
		float sun=1.-smoothstep(.154,.172,length(q-vec2(.311,-.119)));
		vec3 shade=mix(vec3(.115,.033,.052),vec3(.739,.24,.092),smoothstep(.191,.39,p.y));
		float wake=exp(-11.*abs(q.x-.311))*reflection*smoothstep(.177,.211,p.y);
		pic=mix(pic+vec3(1.533,1.74,1.34)*sun,shade+vec3(wake),hill);
		for(int j=0;j<3;j++){
			float k=float(j);
			vec2 r=q-vec2(-.483+.08*sin(ang+k)+.205*k,-.208+.041*k);
			float y=abs(r.y-.036*cos(r.x*36.+.418*sin(t+k)));
			float gull=(1.-smoothstep(.005,.026,y))*(1.-smoothstep(.031,.115,abs(r.x)));
			pic=mix(pic,vec3(.076,.026,.016),gull);
		}
		pic*=mix(.18,1.,1.-smoothstep(.936,.958,2.*max(abs(p.x),abs(p.y))));
		ALBEDO=pic;
		ALPHA=.987;
	}else if(kind==1){
		float h=1.-UV.y;
		float d=abs(p.x)/(.043+.48*h);
		ALBEDO=vec3(1.51,1.284,.982);
		ALPHA=(.62*exp(-6.*d*d)+.295*exp(-2.*d*d))*(1.-smoothstep(.14,1.,h))*(1.-smoothstep(.88,1.,d));
	}else{
		vec2 s=UV*vec2(9.,7.);
		s.y-=.565*t;
		s.x+=.22*sin(s.y+t*.55);
		float a=hash(floor(s));
		vec2 cell=fract(s)-.5;
		cell+=.27*vec2(sin(a*44.),cos(a*81.));
		float dot_lit=sparkle(cell)*smoothstep(.3,.76,a);
		ALBEDO=mix(vec3(2.137,.962,.512),vec3(.82,1.233,2.375),a);
		ALPHA=dot_lit*max(.0,.33+.53*sin(t*1.475+31.*a))*smoothstep(.0,.3,UV.y)*(1.-smoothstep(.811,.994,UV.y));
	}
}
