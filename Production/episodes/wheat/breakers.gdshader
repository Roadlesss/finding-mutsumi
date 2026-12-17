shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec3 sun = vec3(.218,.134,-1.);
uniform float tide=1.;
uniform float drift=0.;
uniform float surf=-4.11;
varying vec3 wp;
float rough(vec2 p){
	vec3 z=fract(p.xyx*.1033);
	z+=dot(z,z.zyx+31.32);
	return fract((z.x+z.z)*z.y);
}
float noise(vec2 p){
	vec2 a=floor(p); vec2 f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(rough(a),rough(a+vec2(1,0)),f.x),mix(rough(a+vec2(0,1)),rough(a+1.),f.x),f.y);
}
float wave(vec2 p,float t){
	float a=sin(.632*p.y+t*1.54+sin(p.x*.893+t*.52));
	float b=sin(.252*p.x-.817*p.y+1.74*t+cos(p.x*.411));
	return .086*a+.051*b+.019*sin(p.x*1.69+1.03*p.y+2.53*t);
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wp.z-=drift;
	VERTEX.y+=wave(wp.xz,TIME)*tide;
	wp.z+=drift;
}
void fragment(){
	vec2 p=wp.xz-vec2(0.,drift);
	vec3 dir=normalize(wp-CAMERA_POSITION_WORLD);
	float t=TIME;
	float y=wave(p,t);
	float a=noise(p*vec2(.651,1.358)+t*vec2(-.21,.474));
	float b=noise(p*vec2(.377,3.789)+t*vec2(.181,-.794));
	float fine=noise(p*vec2(2.84,13.19)+t*vec2(.49,.413));
	vec3 n=normalize(vec3((y-wave(p+vec2(.126,0),t))*6.1+.114*(.503-a),1.,(y-wave(p+vec2(0,.135),t))*5.62+.141*(b-.5)+.117*(.5-fine)));
	vec3 ray=reflect(dir,n);
	float fresnel=pow(1.-abs(dot(-dir,n)),3.17);
	float until=dot(ray,normalize(sun));
	float shine=max(0.,until);
	float path=exp(-5.771*length(ray.xz-normalize(sun).xz));
	float ridges=clamp(a*.71+b*.69+fine*.331-.46,0.,1.);
	vec3 sea=mix(vec3(.018,.081,.147),vec3(.022,.391,.46),smoothstep(-.021,.211,-dir.y));
	sea+=vec3(.054,.206,.177)*ridges*.86;
	sea=mix(sea,vec3(.886,.359,.245),fresnel*.53);
	vec3 reflection=vec3(1.,.426,.183)*path*(.13+.928*ridges);
	reflection+=vec3(1.717,1.123,.466)*pow(shine,59.);
	reflection+=vec3(3.571,2.104,.772)*pow(shine,541.)*smoothstep(.227,.658,fine);
	float l=abs(wp.z-surf+.281*sin(.73*wp.x+t)+.661*sin(t*.933)+.367*a);
	float lace=1.-smoothstep(.18,.91,l);
	float foam=smoothstep(.421,.58,.17*abs(y)+ridges*.96+lace*.59-.443);
	ALBEDO=(sea+reflection)*(.41+.59*tide)+vec3(.536,.874,.819)*foam;
}
