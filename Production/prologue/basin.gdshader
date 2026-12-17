shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
void vertex(){
	vec3 q=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world=q;
}
float spark(vec2 p){
	return .39*sin(p.y+p.x*.64)+.26*cos(p.y*1.774+.773*cos(p.x*1.76))+.24*sin(.659*p.x-p.y*.736);
}
float wakes(vec2 p,vec2 pole,float clock) {
	vec2 d=p-pole;
	float dist=length(d);
	float crest=abs(fract(4.6*dist-.637*clock+.15*cos(d.x*8.))-.5);
	return (1.-smoothstep(.014,.089,crest))*smoothstep(.088,.167,dist)*(1.-smoothstep(.207,.723,dist));
}
void fragment(){
	vec2 w=world.xz;
	float clock=TIME*.717;
	float s=spark(w*vec2(1.36,4.47)+clock)+.37*spark(w*vec2(2.5,7.7)-clock);
	float sparkles=smoothstep(.44,.82,s+.162*cos(w.x*4.61+w.y+clock*2.));
	float rim=pow(1.-abs(dot(normalize(VIEW),normalize(NORMAL))),2.);
	float band=.5+.5*cos(w.x*4.52+s*.66);
	// Reflections of the practical strips are broken up by several independent
	// ripple scales. Keep paper wave scenery readable across the far caustics.
	vec2 ripple=vec2(s,spark(w.yx*vec2(3.27,8.09)-clock*.52));
	vec2 q=w+vec2(.16,.074)*ripple;
	float shade=1.-smoothstep(-14.,4.72,w.y);
	float finer=spark(w*vec2(11.6,42.)-clock*1.13);
	float chop=spark((q*vec2(4.16,17.)+clock*.89)+finer*.21);
	vec3 c=mix(vec3(.002,.116,.217),vec3(.002,.328,.46),.53+.24*s+.13*band);
	c=mix(c,vec3(.015,.127,.262),.38*shade);
	c+=vec3(.013,.026,.041)*chop;
	float filament=1.-smoothstep(.007,.067,abs(s+.391*chop-.013));
	c+=vec3(.022,.103,.116)*filament*(.44+.56*sparkles);
	c=mix(c,vec3(.109,.602,.662),sparkles*.31+rim*.204);
	float curtain=abs(fract(.094*q.x+.5+s*.014)-.5);
	float amber=exp(-34.*curtain)*smoothstep(-.05,.48,chop+finer*.22);
	float skylight=exp(-.24*abs(w.x-3.107))*smoothstep(-.06,.313,chop)*smoothstep(.1,.674,sparkles+.113*finer);
	float glint=smoothstep(.626,.89,s+.176*chop)*smoothstep(-.12,.723,finer+.271*chop);
	float wake=0.;
	for(int i=0;i<6;i++){
		wake+=wakes(w,vec2(-6.086+float(i)*.596,-3.262),clock);
	}
	ALBEDO=c+vec3(.052,.141,.164)*wake;
	EMISSION=.143*c+vec3(1.13,.916,.69)*(glint+amber*.564)+vec3(.109,.254,.29)*skylight;
	ROUGHNESS=.302+.066*finer;
	SPECULAR=.678;
	NORMAL_MAP=vec3(.5+.048*cos(w.x+s)+.016*chop,.5+.064*sin(w.y*3.31+s*1.7)+.031*finer,1.);
}
