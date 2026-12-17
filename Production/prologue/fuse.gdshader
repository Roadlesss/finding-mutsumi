shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;

uniform float time = 0.;
uniform float live = 1.;

float j(float k){return fract(sin(k*33.789)*6928.721);}
float branch(float x,float count,float t){
	float q=x*count;
	return mix(j(floor(q)+t),j(ceil(q)+t),fract(q))-.5;
}
void fragment(){
	float y=.5-UV.y;
	float across=UV.x;
	float group=floor(time*8.);
	float wave=sin(across*3.141593);
	float d=abs(y+wave*(.215+.23*branch(across,11.,group)+.145*branch(across,24.,group+24.)));
	float halo=.24*exp(-d*14.);
	float spark=1.-smoothstep(.006,.014,d);
	float ghost=exp(-abs(y+wave*(.11+.19*branch(across,19.,group+11.)))*142.);
	float opacity=.73+.14*sin(time*7.);
	ALBEDO=vec3(.08,.59,1.32)*halo+vec3(.17,.68,1.56)*ghost*.42+spark*vec3(.61,1.57,2.55);
	ALPHA=live*opacity;
}
