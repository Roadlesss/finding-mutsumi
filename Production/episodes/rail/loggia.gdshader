shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float parted=0.;
uniform float side=1.;
uniform float quiet=0.;
varying vec3 point;

vec3 fold(vec2 p) {
	float u=p.x;
	float down=p.y;
	float gather=parted*(.845+.091*sin(2.83*down));
	float fan=1.032*(1.-gather);
	float a=6.2831853*(3.65*u+.142*sin(down*4.8+u*1.711));
	float wave=.064*sin(a)+.014*sin(2.*a+.511);
	float wind=(.13*sin(3.5*down+6.25*u+2.71*TIME)+.04*sin(3.25*TIME-3.66*down+u))*(1.-quiet)*parted*smoothstep(.16,1.,down);
	float z=side*(1.013-u*fan-.022*sin(.5*a)-.033*wind);
	float y=2.644-2.603*down+.039*(1.-cos(a))*down*down;
	return vec3(-2.346+wave+wind,y,z);
}
void vertex(){
	vec3 p=fold(UV);
	vec3 d=fold(UV+vec2(.001,0.))-p;
	vec3 e=fold(UV+vec2(0.,.001))-p;
	NORMAL=normalize(cross(d,e));
	VERTEX=p;
	point=p;
}
void fragment(){
	float line=min(UV.x,1.-UV.x);
	float piping=(1.-smoothstep(.007,.014,abs(line-.037)))+(1.-smoothstep(.0012,.003,abs(UV.y-.977)));
	float filigree=smoothstep(.66,.94,cos(87.*UV.y+2.*cos(31.42*UV.x)))*smoothstep(.008,.012,line)*(1.-smoothstep(.022,.028,line));
	vec3 red=vec3(.146,.0031,.016)*(.983+.065*sin(339.*UV.x)*sin(823.*UV.y));
	float trim=clamp(piping+filigree,.0,1.);
	ALBEDO=mix(red,vec3(.746,.349,.061),trim);
	ROUGHNESS=mix(.748,.289,trim);
	METALLIC=.82*trim;
	RIM=.36;
	RIM_TINT=.75;
}
