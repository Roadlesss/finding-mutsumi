shader_type sky;
// The hills below are real geometry. The sky keeps the key on the same
// bearing even when the rider turns a full corner or lifts the lens.
float hash21(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float wash(vec2 p){
	vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),u.x),
		mix(hash21(i+vec2(0.,1.)),hash21(i+1.),u.x),u.y);
}
void sky(){
	vec3 ray=normalize(EYEDIR);
	vec3 sun=normalize(vec3(.758,.113,-.653));
	float y=max(.0,ray.y);
	float r=length(sun-ray);
	vec3 c=mix(vec3(1.46,.594,.188),vec3(.605,.188,.287),smoothstep(.0,.267,y));
	c=mix(c,vec3(.099,.105,.34),smoothstep(.171,.581,y));
	vec2 p=ray.xz*(2.6/(y+.147));
	p.x*=.64;
	float cloud=wash(p)*.57+wash(p*2.+.3)*.274+wash(p*4.)*.102+wash(p*9.)*.054;
	float haze=smoothstep(.471,.675,cloud-.061)*smoothstep(.025,.117,y);
	c=mix(c,vec3(.62,.24,.28)+vec3(.685,.354,.11)*smoothstep(.398,.61,1.-cloud),haze*.85);
	c+=vec3(.89,.27,.063)*haze*(1.-smoothstep(.04,.34,y));
	c+=vec3(1.81,.682,.146)*exp(-r*6.653)+vec3(1.44,.82,.209)*exp(-r*14.);
	c+=vec3(4.57,3.484,1.827)*(1.-smoothstep(.051,.0523,r));
	c=mix(c,vec3(.617,.194,.103),smoothstep(-.01,.3,-ray.y));
	COLOR=c;
}
