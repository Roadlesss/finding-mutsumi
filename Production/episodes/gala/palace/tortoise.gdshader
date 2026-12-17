shader_type spatial;
render_mode specular_schlick_ggx;
varying vec2 position;
void vertex() {position=VERTEX.xy;}
float noise(vec2 x){
	vec3 k=fract(x.xyx*vec3(.1031,.1237,.1137));
	k+=dot(k,k.yzx+19.19);
	return fract((k.x+k.y)*k.z);
}
float fleck(vec2 uv){
	vec2 a=floor(uv),f=fract(uv); f=f*f*(3.-2.*f);
	return mix(mix(noise(a),noise(a+vec2(1,0)),f.x),mix(noise(a+vec2(0,1)),noise(a+1.),f.x),f.y);
}
void fragment(){
	vec2 p=position*94.;
	float amber=.51*fleck(p*.64)+.31*fleck(p*1.72)+.18*fleck(p*3.3);
	ALBEDO=mix(vec3(.07,.01,.012),vec3(.38,.052,.021),smoothstep(.23,.64,amber));
	ALBEDO=mix(ALBEDO,vec3(.77,.298,.073),smoothstep(.65,.82,amber)*.81);
	CLEARCOAT=.78;
	CLEARCOAT_ROUGHNESS=.15;
	ROUGHNESS=.326+.065*amber;
}