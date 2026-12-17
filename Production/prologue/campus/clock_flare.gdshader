shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled,blend_add;
uniform float light=1.;
void fragment(){
	vec2 d=UV-.5;
	float angle=atan(d.y,d.x);
	float r=length(d);
	float shaft=.09+.18*pow(abs(sin(angle*5.)),4.)+.22*pow(abs(cos(angle*13.)),8.);
	float streak=exp(-abs(d.y)*191.)*.588;
	float veil=(.522+shaft)*exp(-r*9.745)+streak*exp(-r*6.512);
	float star=1.-smoothstep(.014,.045,r);
	ALBEDO=mix(vec3(1.229,.714,.34),vec3(1.272,1.12,.94),star)*(veil+.779*star);
	ALPHA=light*(1.-smoothstep(.238,.491,r));
}