shader_type spatial;
render_mode cull_disabled;
uniform float wind=0.;
uniform float course=-1.;
uniform float ready=0.;

void vertex(){
	float seam=pow(max(0.,sin(UV.x*3.14159)),.82);
	float swell=cos(3.14159*(UV.y-.5));
	VERTEX.z+=seam*swell*wind*(.453+.087*sin(UV.x*9.3+TIME*3.));
}
float stroke(float d, float r){
	float a=max(.001,fwidth(d)*.625);
	return 1.-smoothstep(r-a,r+a,abs(d));
}
float segment(vec2 p,vec2 a,vec2 b){
	vec2 d=b-a;
	return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.));
}
float arrow(vec2 p,vec2 end,vec2 tangent){
	vec2 d=normalize(tangent);
	vec2 m=vec2(d.y,-d.x)*.057;
	vec2 h=end-d*.109;
	return stroke(min(segment(p,h+m,end),segment(p,h-m,end)),.014);
}
float bridge(vec2 p){
	p=abs(p);
	float base=segment(p,vec2(.0,.062),vec2(.246,.062));
	float block=segment(p,vec2(.246,-.062),vec2(.246,.062));
	float webs=abs(p.y-.062+abs(fract(p.x/.123)*2.-1.)*.124);
	float cross=step(p.x,.246)*stroke(webs,.012);
	return max(max(stroke(min(base,block),.016),cross),stroke(segment(p,vec2(.173,.059),vec2(.173,.152)),.012));
}
float portal(vec2 p){
	float frame=length(vec2(p.x,max(0.,p.y)))-.137;
	float door=step(-.134,p.y)*stroke(frame,.018);
	float step1=segment(p,vec2(-.181,-.133),vec2(.181,-.133));
	float step2=segment(p,vec2(-.217,-.179),vec2(.217,-.179));
	return max(door,stroke(min(step1,step2),.013));
}
float fibre(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1051,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 st=UV;
	float seam=abs(fract(st.x*5.)-.5);
	float inch=abs(fract(st.y*63.)-.5);
	float cotton=fibre(floor(st*vec2(1232.,1036.)));
	vec3 cream=vec3(.847,.736,.523);
	vec3 top=vec3(.73,.491,.309);
	float rim=max(abs(st.x-.5),abs(st.y-.5));
	vec3 base=mix(top,cream,smoothstep(.021,.37,st.y));
	vec3 color=mix(base,vec3(.031,.211,.25),smoothstep(.462,.469,rim));
	color=mix(color,vec3(.605,.402,.183),smoothstep(.477,.482,rim));
	float running=step(.22,inch)*(1.-smoothstep(.0015,.002,abs(rim-.452)));
	float weave=.039*cos(st.y*330.)+.024*sin(st.x*1075.)*cos(st.y*943.);
	color*=.886+.08*cos(st.x*31.416-.3)-.113*step(.49,seam)-.218*running+weave+.073*cotton;
	vec2 p=(st-.5)*vec2(3.07,-3.246);
	vec2 d=p-vec2(-1.178,-.592);
	float b=clamp(d.x/1.849,0.,1.);
	float low=d.y-.135*b-.049*sin(b*3.14159);
	float dots=step(.38,fract(d.x*10.41+.15-TIME*.792));
	float down=step(.068,d.x)*step(d.x,1.849)*dots*stroke(low,.009);
	down=max(down,arrow(d,vec2(1.855,.134),vec2(1.,0.)));
	float truss=bridge(p-vec2(.831,1.049));
	float exit_door=portal(p-vec2(1.033,-.446));
	float light=step(-.5,course);
	float foil=1.-light*(1.-course)*.49;
	float cyan=1.-light*course*.49;
	float silk=.79+.21*ready;
	color=mix(color,vec3(.382,.056,.013),silk*foil*truss);
	color=mix(color,vec3(.01,.088,.158),silk*cyan*max(.926*down,exit_door));
	float start_d=segment(p,vec2(-1.336,-.592),vec2(-1.178,-.592));
	color=mix(color,vec3(.013,.08,.121),stroke(start_d,.031));
	color=mix(color,vec3(.974,.924,.744),stroke(start_d,.016));
	ALBEDO=color;
	EMISSION=color*.043;
	ROUGHNESS=.73+weave;
	NORMAL_MAP=vec3(.5+.049*cos(st.x*31.416),.5+.019*sin(st.y*330.),1.);
}
