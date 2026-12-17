shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 ground:source_color=vec4(.918,.769,.479,1.);
uniform vec4 ink:source_color=vec4(.216,.118,.113,1.);
uniform float width=1.;
uniform float height=1.;
uniform int motif=0;
uniform float breeze=0.;
uniform float stage=0.;
uniform bool flip=false;
varying vec2 local;
void vertex(){
	local=vec2(UV.x,1.-UV.y);
	float slack=sin(UV.x*3.14159)*sin(UV.y*3.14159);
	float wave=sin(TIME*1.04+UV.y*4.14)*.071+sin(TIME*.71+UV.y*10.6-UV.x*3.1)*.053;
	VERTEX.z+=breeze*slack*(.43+wave);
	VERTEX.z-=breeze*.0056*sin(38.*local.x+4.*local.y)*slack;
}
float band(float d,float m,float t,float aa){return 1.-smoothstep(t,t+aa,abs(d-m));}
void fragment(){
	vec2 uv=local;
	if(flip)uv.x=1.-uv.x;
	vec2 margin=min(uv,1.-uv)*vec2(width,height);
	float m=min(margin.x,margin.y);
	vec2 p=(uv-.5)*vec2(width,height);
	float aa=clamp(fwidth(p.x),.0001,.067);
	vec3 c=ground.rgb;
	float lining=band(m,.033,.004,aa)+band(m,.079,.00188,aa);
	float light=.0;
	if(motif==1||motif==2){
		// Two woven pennants mark the direction of rebound on the gate.
		float h=length(p);
		float r=atan(p.y,p.x);
		float meter=.15+floor(3.*uv.x)*.0;
		float medallion=band(h,.292,.008,aa)+band(h,.264,.0037,aa);
		float burst=(1.-smoothstep(.006,.008+aa,abs(fract((r+.19)*4.45634)-.5)*h))*smoothstep(.326,.343,h)*(1.-smoothstep(.42,.455,h));
		float star=(1.-smoothstep(.138,.149+aa,pow(abs(p.x),.69)+pow(abs(p.y),.69)-.168));
		lining+=medallion+burst+star;
		if(motif==2)lining=max(lining,band(abs(p.x),.114,.029,aa)*(1.-smoothstep(.127,.16,abs(p.y))));
	}else if(motif==3){
		float phi=atan(p.y,p.x);
		float ray=1.-smoothstep(.095,.133,abs(fract(21.*phi/6.283)-.5));
		float h=length(p);
		lining+=ray*smoothstep(.412,.478,h)*.24+band(h,.372,.021,aa);
		lining+=1.-smoothstep(.343,.357,pow(abs(p.x),.75)+pow(abs(p.y),.75));
		lining+=band(m,.426,.018,aa);
		c*=.967+.043*step(.5,fract(uv.x*8.));
	}else if(motif==4){
		float h=length(p);
		float r=atan(p.y,p.x);
		lining+=band(h,.411,.003,aa);
		float rim=1.-smoothstep(.075,.19,min(margin.x,margin.y));
		light=.205*rim+.029*sin(4.*p.x);
		c*=1.-.04*smoothstep(.42,.951,uv.y);
	}else if(motif==5){
		// directional gusts are moving highlights in the fabric, never a guide path
		lining+=band(m,.171,.007,aa);
		float stroke=abs(abs(p.x)+(.89*p.y)-.139);
		lining+=band(stroke,.0,.062,aa)*(1.-smoothstep(.411,.437,abs(p.x)))*smoothstep(-.4,-.31,p.y);
	}
	vec2 grain=vec2(sin(783.*p.x),cos(445.*p.y));
	float sharp=clamp(1.-max(fwidth(p.x),fwidth(p.y))*215.,0.,1.);
	vec3 result=mix(c,ink.rgb,min(lining,1.))*(.99+.017*sharp*grain.x*grain.y+.011*cos(36.*p.x));
	ALBEDO=result;
	ROUGHNESS=.822-.084*grain.y*sharp;
	EMISSION=result*(.036+stage+light);
}