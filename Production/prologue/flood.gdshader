shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled,fog_disabled;
uniform float burn=.57;
uniform float ratio=1.;
uniform float kind=0.;
uniform vec4 tone:source_color=vec4(1.,.66,.266,1.);
void fragment(){
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	if(r>1.)discard;
	vec3 c=tone.rgb;
	float v=(1.-smoothstep(.0,1.,r))*(1.-smoothstep(.5,1.,r));
	if(kind<.5){
		float angle=atan(p.y,p.x);
		v*=.249+.644*max(.0,cos(6.*angle))*.52+.018*sin(32.*angle)+.029*cos(15.*angle);
		v+=.142*pow(max(0.,1.-abs(p.y)),73.)*max(.0,1.-abs(p.x));
	}else{
		float ray=max(.0,.83*sin(24.78*p.y+4.2*p.x+TIME*9.274)+.173);
		v*=ray*ray;
	}
	ALBEDO=c;
	ALPHA=clamp(v*burn,.0,1.);
}