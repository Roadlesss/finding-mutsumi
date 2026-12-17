shader_type canvas_item;
render_mode unshaded;
uniform vec3 dye : source_color;
uniform float clock=0.;
uniform vec2 surface=vec2(1600.,900.);
uniform bool still=false;
float grain(vec2 p){
	vec3 u=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	u+=dot(u,u.yzx+19.19);
	return fract((u.x+u.y)*u.z);
}
void fragment(){
	vec2 p=(UV-vec2(.5))*vec2(surface.x/surface.y,1.);
	float t=still?.51:clock;
	float v=smoothstep(.12,1.1,length(p*vec2(.9,1.5)));
	float a=sin(t*.63)*.11;
	float beam=exp(-6.6*abs(p.y+p.x*(.22+a)-.02));
	float tint=exp(-2.4*length(p+vec2(.23,.24)));
	vec3 color=mix(vec3(.048,.068,.105),vec3(.019,.023,.042),v);
	color+=dye*(.108*tint+.038*beam);
	color+=vec3(.25,.074,.033)*(.48+.38*sin(t*.97))*exp(-9.*length(vec2(p.x+surface.x/surface.y*.48,p.y+.26)));
	color+=vec3(.021,.055,.102)*exp(-5.*length(vec2(p.x-.72,p.y-.23)));
	float flicker=floor(t*14.);
	vec2 coord=floor(FRAGCOORD.xy/1.3);
	color+=(grain(coord+flicker*11.)-.5)*.022;
	vec2 box=vec2(46.,42.);
	vec2 air=p*box-vec2(.9+sin(t*.219),t*.337);
	vec2 dust=fract(air)-.5;
	float mote=grain(floor(air));
	float freckle=smoothstep(.82,1.,mote)*(1.-smoothstep(.006,.044,length(dust)));
	color+=dye*freckle*.52*beam;
	COLOR=vec4(color,1.)*COLOR;
}
