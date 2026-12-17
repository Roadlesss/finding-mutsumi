shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform float phase=0.;
uniform float strength=1.;
const float TAU6=6.28318531;
float stroke(float d,float w){
	return 1.-smoothstep(w,w+.0069,abs(d));
}
float series(float ang,float size){
	return abs(fract(ang*size/TAU6+.5)-.5);
}
void fragment(){
	vec2 pos=(UV-.5)*2.;
	float d=length(pos);
	float a=atan(pos.y,pos.x+.00001);
	float s=phase*1.34;
	float pulse=.56+.44*sin(phase*4.2);
	float cut=series(a-s,4.);
	float opposite=series(a+s*.43,7.);
	float fin=series(a+s*.78,36.);
	float claw=step(.05,cut)*stroke(d-.812,.017);
	float rim=stroke(d-.878,.0065)*step(.146,opposite);
	float ticks=step(fin,.075)*step(.85,d)*step(d,.951)*step(.118,cut);
	float inner=step(.258,cut)*stroke(d-.706,.009);
	float point=step(.55,d)*step(d,.78)*step(cut,(d-.55)*.298)*step(cut,.078);
	float blade=stroke(d-.966,.005)*step(.121,cut);
	float spark=pow(clamp(.5+.5*cos(a+s*1.33),.0,1.),8.);
	vec3 scarlet=vec3(1.,.007,.012);
	vec3 gilt=vec3(1.,.584,.076);
	float arc=max(max(claw,rim),max(ticks,blade));
	float top=max(max(point,inner),rim);
	float fog=exp(-pow(abs(d-.82)*10.,2.))*(.16+.25*pulse);
	ALBEDO=mix(scarlet,gilt,top);
	EMISSION=ALBEDO*(1.44+spark*2.7);
	ALPHA=clamp(max(max(arc,top),fog)*strength,.0,1.);
}
