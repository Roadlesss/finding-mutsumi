shader_type spatial;
render_mode cull_disabled;
uniform vec2 scale_m=vec2(7.92,36.89);
float hash(vec2 z){
	vec3 p=fract(z.xyx*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float patches(vec2 uv){
	vec2 p=floor(uv);
	vec2 f=fract(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(p),hash(p+vec2(1,0)),f.x),mix(hash(p+vec2(0,1)),hash(p+1.),f.x),f.y);
}
void fragment(){
	vec2 p=UV*scale_m;
	vec2 tiles=p*vec2(2.083,2.545);
	float stone=hash(floor(tiles));
	float s=patches(tiles*vec2(1.1,.82)+vec2(0.24))+patches(p*5.4)*.29+patches(p*19.)*.086;
	float w=smoothstep(.62,.735,s);
	vec2 c=abs(fract(tiles)-.5);
	float seam=smoothstep(.472,.49,max(c.x,c.y));
	vec3 v=mix(vec3(.029,.046,.051),vec3(.063,.089,.093),stone)*mix(1.,.61,w);
	ALBEDO=mix(v,vec3(.011,.019,.021),seam);
	ROUGHNESS=mix(.61,.146,w)+.136*seam;
	SPECULAR=.45;
	NORMAL_MAP=vec3(.497+patches(p*vec2(5.0,26.))*.009,.49+.015*patches(tiles),1.);
}
