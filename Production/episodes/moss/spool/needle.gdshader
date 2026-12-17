shader_type spatial;
render_mode cull_disabled;
uniform vec3 hue:source_color=vec3(.6,.2,.6);
uniform float power=0.;
uniform float spin=0.;
uniform float quiet=0.;
uniform int kind=0;
uniform sampler2D mother_of_pearl:source_color,filter_linear_mipmap,repeat_enable;
varying vec3 here;
vec3 enamel(float h) {
	return .07+.85*pow(.5+.5*cos(6.2831853*(vec3(.0,.34,.658)+h)),vec3(1.36));
}
void vertex(){here=VERTEX;}
void fragment(){
	vec3 dye=texture(mother_of_pearl,UV*vec2(3.7,2.1)).rgb;
	vec3 vivid=enamel(.13*sin(spin*.336)+.06*spin+here.x*.26);
	vec3 surface=hue*(.73+.24*dye);
	float fleck=pow(max(.0,dot(normalize(VIEW),normalize(NORMAL))),7.);
	if(kind==0) {
		// Staggered inlaid glass tiles. Use spatial phase so that the
		// alternating downbeat never flashes the entire image at once.
		vec2 p=here.xz*vec2(10.,11.);
		vec2 id=floor(p+.5);
		vec2 delta=abs(fract(p+.5)-.5);
		float edge=max(delta.x,delta.y);
		float grout=1.-smoothstep(.462,.499,edge);
		float bar=length(id*vec2(.8,1.1));
		float crest=.5+.5*cos(spin*.93-1.46*bar+id.y*.37);
		float pulse=mix(.38,crest,1.-quiet);
		vec3 color=enamel(.036*spin+id.x*.051+id.y*.048+.157*sin(.82*bar+.36*spin));
		ALBEDO=mix(vec3(.26,.09,.038),color*.44,grout)*(.71+.314*dye);
		METALLIC=.36;
		ROUGHNESS=.195;
		EMISSION=color*grout*(.17+(.33+.45*power)*pulse*pulse);
	} else if(kind==1) {
		ALBEDO=surface;
		EMISSION=mix(hue,vivid,.37)*(1.11+2.24*power);
		METALLIC=.043;
		ROUGHNESS=.251;
	} else {
		vec3 r=reflect(-normalize(VIEW),normalize(NORMAL));
		float flare=pow(max(0.,dot(r,normalize(vec3(.42,.15,.87)))),17.);
		float stars=pow(max(0.,cos(r.y*12.8+r.x*6.+spin)),16.);
		ALBEDO=hue*.79;
		ROUGHNESS=.084;
		METALLIC=.87;
		EMISSION=enamel(r.z*.231+r.x*.379+spin*.023)*(.3+stars*.84+fleck*.31)+vec3(2.,1.37,.87)*flare;
	}
}
