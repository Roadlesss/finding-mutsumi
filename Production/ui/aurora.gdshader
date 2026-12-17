shader_type canvas_item;
render_mode unshaded;
// Optical wash under the type only. No box and no trim. The melody of the
// menu comes from the reflected caustic and pendulum, not the darkening.
uniform int reel=6;
uniform float reveal=0.;
uniform float gloss=2.;
void fragment() {
	vec2 uv=UV;
	float a=smoothstep(.0,.13,uv.x)*smoothstep(.0,.14,1.-uv.x);
	a*=smoothstep(0.,.29,uv.y)*smoothstep(0.,.29,1.-uv.y);
	float y=uv.y-.5;
	if (reel==5){
		float d=uv.x+abs(y)*.23-gloss;
		float s=pow(1.-clamp(abs(d)*4.6,0.,1.),3.);
		float layer=pow(1.-clamp(abs(d-.041)*25.,0.,1.),2.)*.31;
		float v=abs(.58-uv.x)*.39;
		a*=smoothstep(-.11,.12,uv.y+v+.82*reveal-.822);
		COLOR*=vec4(mix(vec3(.108,.014,.08),vec3(.82,.518,.34),s*.32+layer),a*(.685+.08*abs(y)));
	}else{
		a*=smoothstep(-.074,.167,uv.x+1.17*reveal-1.);
		float s=pow(1.-clamp(abs(uv.x-gloss)*7.0,0.,1.),3.);
		float fringe=sin(uv.y*108.)*.012;
		COLOR*=vec4(mix(vec3(.002,.027,.083),vec3(.035,.421,.62),s*.537)+fringe,.735*a);
	}
}
