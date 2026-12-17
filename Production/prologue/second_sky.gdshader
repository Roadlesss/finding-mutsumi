shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// A hand-painted cyclorama under tungsten light. The light-box sun,
// scaffolding and sails occupy the space in front of this curved flat.
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float seed(vec2 v){ vec3 p=fract(v.xyx*vec3(.1031,.11369,.13787)); p+=dot(p,p.yzx+19.19);return fract((p.x+p.y)*p.z); }
float ink(vec2 q){
	vec2 i=floor(q);vec2 f=fract(q);
	f=f*f*(3.-2.*f);
	return mix(mix(seed(i),seed(i+vec2(1.,0.)),f.x),mix(seed(i+vec2(0.,1.)),seed(i+1.),f.x),f.y);
}
float paint(vec2 q){
	vec2 u=mat2(vec2(1.92,.662),vec2(-.662,1.92))*q;
	return .56*ink(q)+.29*ink(u+1.)+.128*ink(u*2.27)+.064*ink(u*4.367);
}
void fragment(){
	vec3 p=world-vec3(2.,0.,-61.);
	float t=(p.y-4.75)*.02174;
	float seed0=ink(world.xy*vec2(6.,48.));
	vec2 uv=vec2(p.x+p.z*.245,p.y);
	float dust=paint(uv*vec2(.059,.197)+.006*TIME);
	vec3 dusk=mix(vec3(1.462,.344,.091),vec3(.553,.108,.149),smoothstep(.01,.475,t));
	dusk=mix(dusk,vec3(.055,.079,.2),smoothstep(.236,.89,t+.164*dust));
	float d=length((world-vec3(2.,12.1,-100.))*vec3(.82,1.,1.));
	dusk+=vec3(.877,.54,.147)*exp(-d*.056);
	float cld=paint(uv*vec2(.086,.398)+vec2(.3*dust,.3*dust));
	float cloud=cld*.511+dust*.489-.184*exp(-d*.053);
	dusk=mix(dusk,mix(vec3(1.51,.43,.139),vec3(.112,.059,.147),smoothstep(.518,.716,cloud)),smoothstep(.495,.57,cloud)*.894);
	float base=paint(vec2(uv.x*.084,world.z*.081));
	dusk=mix(dusk,vec3(.221,.041,.121),1.-smoothstep(.13,.194,base*.127+t+.085));
	dusk+=vec3(.435,.19,.142)*exp(-abs(t)*13.);
	ALBEDO=dusk*(.967+.059*seed0);
}