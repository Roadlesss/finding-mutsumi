shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,shadows_disabled;
uniform float seconds=0.;
uniform float homecoming : hint_range(0.,1.) = 0.;
varying vec3 world;
float hash(vec2 p) {
	p=fract(p*vec2(123.34,345.45));
	p+=dot(p,p+34.34);
	return fract(p.x*p.y);
}
float ridge(float x){
	return .27*sin(3.3*x)+.48*cos(8.*x)+.21*sin(13.*x)+.098*cos(21.*x)+.068*sin(43.*x);
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 st=world.xy*.18+vec2(0.,.215);
	vec3 color=mix(vec3(.81,.963,.98),vec3(.084,.59,.796),smoothstep(.30,.79,st.y));
	float c=st.x+seconds*.006;
	float cloud=.594+.093*ridge(c*1.8)+.032*ridge(c*4.);
	float rim=smoothstep(-.008,.0,st.y-.485+.014*sin(c*7.))*smoothstep(-.006,.0,cloud-st.y);
	color=mix(color,mix(vec3(.89,.92,.963),vec3(1.,.985,.89),smoothstep(.02,.08,st.y-.475)),rim);
	color=mix(color,vec3(.965,.984,.954),.98*step(.0,st.y-.466)*step(st.y,.477+.008*ridge(c)));
	color=mix(color,vec3(.43,.72,.822),step(st.y,.416+.089*ridge(st.x+.24)));
	color=mix(color,vec3(.247,.553,.697),step(st.y,.31+.083*ridge(st.x*2.)));
	if(st.y<.30){
		float depth=(.30-st.y);
		color=mix(vec3(.08,.431,.701),vec3(.164,.761,.782),smoothstep(.01,.395,depth));
		vec2 p=vec2(st.x,st.y*5.)*26./(.55+depth);
		vec2 band=vec2(floor(p.x*.27),floor(p.y));
		float wave=hash(band);
		float stripe=step(abs(fract(p.y)-.5),.09)*step(.82,wave);
		color+=vec3(.09,.105,.15)*stripe;
		float spark=step(.55,wave)*step(.08,fract(p.y))*step(fract(p.y),.38)*smoothstep(.78,.97,sin(wave*62.+seconds*1.82));
		color+=spark*vec3(.84,.88,.78);
	}
	// The last chapter lends daylight to the sea, without tinting the menu.
	vec3 peach=mix(vec3(.13,.105,.109),vec3(1.,.679,.411),smoothstep(.19,.45,st.y));
	float sky=smoothstep(.24,.439,st.y)*(1.-smoothstep(.445,.71,st.y));
	vec3 dawn=color*vec3(1.095,.967,.91)+peach*sky*.245;
	ALBEDO=mix(color,dawn,homecoming);
}
