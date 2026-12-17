shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never,shadows_disabled;
uniform float distance_bank=0.;
uniform float wind=1.;
float rand(vec2 p){
	vec3 k=fract(p.xyx*vec3(.1419,.1271,.1357));
	k+=dot(k,k.yzx+17.8617);
	return fract((k.x+k.y)*k.z);
}
float fold(vec2 v){
	vec2 p=floor(v),a=fract(v);
	a=a*a*(3.-2.*a);
	return mix(mix(rand(p),rand(p+vec2(1,0)),a.x),mix(rand(p+vec2(0,1)),rand(p+vec2(1)),a.x),a.y);
}
float wisp(vec2 p){
	mat2 turn=mat2(vec2(1.747,-1.399),vec2(1.399,1.747));
	float n=fold(p)*.581;
	p=turn*p;
	n+=.294*fold(p);
	p=turn*p;
	n+=.081*fold(p);
	p=turn*p;
	n+=.044*fold(p);
	return n;
}
void fragment(){
	vec2 pos=vec2(UV.x*16.87,UV.y*3.937)+vec2(distance_bank+TIME*.034*wind,distance_bank*.816);
	pos.y+=sin(.627*pos.x+TIME*.093*wind)*.164+cos(2.697*pos.x+TIME*.322*wind)*.053;
	float cover=wisp(pos);
	float terrace=UV.y+.631*(cover-.46)+.033*sin(pos.x*2.69);
	float lit=1.-smoothstep(.428,.471,terrace);
	float lobe=smoothstep(.433,.56,wisp(pos+vec2(.153,-.221)));
	float rims=smoothstep(.441,.481,cover);
	vec3 sky=mix(vec3(.719,1.677,2.642),vec3(2.227,2.749,3.427),rims);
	sky=mix(sky,vec3(3.359,3.743,4.021),lobe)*(.77+.311*lit);
	vec3 glint=vec3(2.183,1.926,1.481)*(1.-smoothstep(.291,.402,terrace));
	ALBEDO=sky+glint;
	ALPHA=smoothstep(.273,.294,terrace)*smoothstep(.0,.224,UV.x)*smoothstep(.0,.224,1.-UV.x);
}