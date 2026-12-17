shader_type spatial;
render_mode unshaded, cull_back;
uniform float phase=0.;
uniform float gate=.0;
void fragment(){
	vec2 p=(UV-.5)*vec2(1.78,1.);
	p*=1.+.046*dot(p,p);
	vec2 d=abs(fract(p*12.+.021)-.5);
	float raster=smoothstep(.412,.484,max(d.x,d.y));
	float t=TIME+phase;
	float f=sin(39.*p.x+t)*.084*cos(17.*p.x+7.4*t);
	float signal=f+cos(9.*p.x+t*3.71)*.05+sin(91.*p.x+t*7.74)*.012;
	signal*=.6+.8*gate;
	float wave=exp(-abs(p.y-signal)*69.);
	float roll=fract((p.x+.89)/1.78-t*.71);
	vec3 colour=mix(vec3(.004,.023,.038),vec3(.014,.146,.181),raster*.56+roll*.161);
	colour+=mix(vec3(.121,1.,.74),vec3(1.,.432,.113),gate)*(1.16*wave+.064*exp(-abs(p.y)*14.))*(.38+roll);
	colour+=vec3(.065,.143,.081)*smoothstep(.93,.96,roll);
	colour*=.851+.149*cos(UV.y*348.);
	ALBEDO=colour;
}
