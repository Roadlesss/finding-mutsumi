shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform float tension = 0.;
uniform float warning = 0.;
uniform float reach = 0.;
uniform float sway = 0.;

float line(vec2 p, vec2 a, vec2 b, float w){
	vec2 u=p-a, v=b-a;
	return 1.-smoothstep(w,w+.013,length(u-v*clamp(dot(u,v)/dot(v,v),0.,1.)));
}

void fragment(){
	vec2 q=vec2((UV.x-.5)*3.6, UV.y*3.);
	q.x+=.077*sway*q.y;
	vec2 k=vec2(abs(q.x),q.y);
	float coat=line(k,vec2(.0,.95),vec2(.0,1.79),.32);
	float sleeve=line(k,vec2(.11,1.57),vec2(.73,1.228+.676*tension),.153);
	float fan=line(k,vec2(.168,1.339),vec2(.53,.71),.184);
	float leg=line(k,vec2(.18,.3),vec2(.188,.85),.106);
	float hat=line(k,vec2(.02,2.09),vec2(.17,2.09),.21);
	float visor=line(k,vec2(.03,1.98),vec2(.364,1.98),.062);
	float feather=line(k,vec2(.17,1.44),vec2(.891+.31*tension,.72+.942*tension),.066);
	feather=max(feather,line(k,vec2(.191,1.49),vec2(.768+.358*tension,.647+.526*tension),.068));
	float bill=line(k,vec2(.067,1.792),vec2(.023,1.68),.019);
	float arm=line(q,vec2(.66,1.21+.675*tension),vec2(1.72,1.015+1.616*tension),.072);
	float silhouette=max(max(max(sleeve,coat),max(leg,fan)),max(max(hat,visor),max(feather,arm)));
	float radius=length(vec2(q.x*1.18,q.y-1.84));
	float eye=(1.-smoothstep(.112,.13,radius))*smoothstep(.025,.037,abs(q.x));
	vec3 ink=mix(vec3(.009,.004,.024),vec3(.42,.027,.013),tension);
	vec3 seam=vec3(1.8,.23,.027)*(.54+1.68*tension);
	ALBEDO=mix(ink,seam,max(eye,bill*.49));
	ALPHA=silhouette*max(eye,.49+.11*warning)*reach;
}
