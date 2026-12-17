shader_type fog;

float hash3(vec3 p){
	p=fract(p*.1031);
	p+=dot(p,p.zyx+31.32);
	return fract((p.x+p.y)*p.z);
}
float smoke(vec3 p){
	vec3 i=floor(p);
	vec3 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),mix(hash3(i+vec3(0,1,1)),hash3(i+1.),f.x),f.y),f.z);
}
void fog(){
	vec3 p=UVW-vec3(.5,.0,.5);
	vec3 w=WORLD_POSITION*.537-vec3(.116,.621,.034)*TIME;
	float a=smoke(w);
	float b=smoke(w*2.13+a);
	float c=smoke(w.zxy*4.32+b);
	float turbulence=a*.53+b*.328+c*.142;
	float col=length(p.xz-vec2(p.y*.087,.016)*sin(w.y*.828));
	float bloom=1.-smoothstep(.093,.303+.173*p.y,col);
	float ramp=smoothstep(.0,.147,p.y)*(1.-smoothstep(.455,1.,p.y));
	DENSITY=bloom*ramp*smoothstep(.097,.82,turbulence)*.168;
	ALBEDO=mix(vec3(.172,.116,.064),vec3(.326,.413,.542),smoothstep(.1,.641,p.y));
	EMISSION=vec3(.93,.168,.012)*exp(-p.y*6.17)*bloom*ramp*(.33+.86*c);
}
