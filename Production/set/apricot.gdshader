shader_type spatial;
render_mode unshaded,cull_disabled;
float cloud(vec2 p,vec2 at,vec2 s){
    vec2 q=(p-at)/s;
    return 1.-smoothstep(.976,1.,length(q));
}
void fragment(){
	vec2 p=vec2(UV.x*9.6,UV.y*3.24);
	float h=1.-UV.y;
	vec3 c=mix(vec3(.98,.322,.184),vec3(1.,.557,.303),smoothstep(.06,.428,h));
	c=mix(c,vec3(.331,.403,.654),smoothstep(.396,.88,h));
	c=mix(c,vec3(.088,.215,.438),smoothstep(.78,1.,h));
	vec2 rel=p-vec2(3.56,1.37);
	float d=length(rel);
	c+=vec3(.64,.23,.048)*exp(-d*2.8);
	float disk=1.-smoothstep(.304,.309,d);
	c=mix(c,vec3(1.72,1.29,.68),disk);
	float w=cloud(p,vec2(2.57,1.045),vec2(.75,.048))+cloud(p,vec2(2.51,1.045),vec2(.245,.088))+cloud(p,vec2(2.79,1.031),vec2(.282,.053));
	w+=cloud(p,vec2(4.26,1.33),vec2(.618,.027))+cloud(p,vec2(5.23,1.81),vec2(1.92,.061));
	w+=cloud(p,vec2(3.12,1.64),vec2(.45,.019))+cloud(p,vec2(1.28,1.37),vec2(.707,.036));
	ALBEDO=mix(c,vec3(1.32,.652,.411),clamp(w*.74,0.,1.))*.64;
}
