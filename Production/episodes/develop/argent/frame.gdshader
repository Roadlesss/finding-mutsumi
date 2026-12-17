shader_type canvas_item;
uniform float reveal=1.;
uniform float ratio=4.;
uniform float wet=.0;
void fragment(){
	vec2 p=UV;
	float ink=step(.037,p.x)*step(p.x,.963);
	float hole=step(.25,fract(p.x*ratio*3.7))*step(.057,abs(p.y-.5)-.314)*step(abs(p.y-.5),.429);
	float seam=step(.455,abs(p.y-.5));
	float tide=smoothstep(-.05,.03,reveal*1.23-p.x+.05*sin(11.*p.y+3.*p.x)-.051);
	vec3 base=mix(vec3(.114,.044,.062),vec3(.272,.075,.056),wet*.7);
	float polish=exp(-13.*abs(p.x-.872*reveal+.04*p.y));
	base+=vec3(.66,.112,.09)*seam+vec3(.147,.109,.082)*polish;
	COLOR=vec4(base,COLOR.a*tide*ink*(1.-hole)*.91);
}
