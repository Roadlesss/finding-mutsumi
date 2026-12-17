shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash2(vec2 p) {
	vec3 p3=fract(p.xyx*vec3(.1031,.11369,.13787));
	p3+=dot(p3,p3.yzx+19.19);
	return fract((p3.x+p3.y)*p3.z);
}
float value(vec2 a){
	vec2 i=floor(a), f=fract(a);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1.)),f.x),f.y);
}
float cumulus(vec2 uv){
	float s=0.;
	mat2 b=mat2(vec2(1.83,1.21),vec2(-1.21,1.83));
	s+=value(uv)*.63;uv=b*uv;
	s+=value(uv)*.25;uv=b*uv;
	s+=value(uv)*.09;uv=b*uv;
	s+=value(uv)*.03;
	return s;
}
uniform float panel_index=0.;
void fragment(){
	if(panel_index<.5 && abs(pos.x-3.53)<1.413 && pos.y>5.30 && pos.y<9.18){discard;}
	vec2 uv=UV;
	vec2 q=uv*vec2(18.,8.)+vec2(panel_index*2.,0.);
	float y=1.-uv.y;
	float wash=value(q*vec2(2.,.519));
	float ribs=smoothstep(.48,.493,abs(fract(q.x)-.5));
	vec3 color=mix(vec3(.024,.169,.428),vec3(.0016,.024,.121),smoothstep(.275,.842,y));
	float h=y-.045*sin(q.x*1.14)-.031*sin(q.x*3.+2.);
	color=mix(color,vec3(.09,.607,.895),1.-smoothstep(.204,.402,h));
	float caustic=.5+.5*sin(6.*uv.x+1.2*sin(13.*uv.y)+.373);
	float m=cumulus(vec2(q.x*.75,q.y*1.637+1.5));
	color*=.871+.16*caustic+.16*wash-.083*ribs;
	float low_cloud=cumulus(q*vec2(.48,.617)+vec2(3.68,1.22));
	float fringe=1.-smoothstep(.002,.026,abs(m-.512));
	color=mix(color,vec3(.083,.389,.632),smoothstep(.418,.543,low_cloud)*.337);
	color=mix(color,vec3(.217,.584,.852),smoothstep(.503,.565,m)*.348);
	color+=vec3(.012,.038,.051)*fringe;
	// Shallow folds, double stitching and cool / warm spill from interleaved lamps.
	float fold=.028*sin(q.x*7.73+.149*sin(2.*q.y))+.023*cos(q.x*14.81);
	float slash=abs(fract(.233*q.x+.045*q.y)-.5);
	float light=exp(-26.*slash*slash/(.22+uv.y))*smoothstep(.021,.37,uv.y);
	float seam=1.-smoothstep(.001,.015,abs(fract(q.x)-.022));
	color*=.948+fold+.122*light-.046*seam+.052*hash2(floor(pos.xy*141.));
	color+=vec3(.064,.067,.033)*light*smoothstep(.23,.74,y);
	color+=vec3(.011,.046,.071)*(1.-smoothstep(.21,.511,y));
	ALBEDO=color;
}
