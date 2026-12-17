shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform float clock=0.;
float n(float n0) { return fract(sin(n0*173.712)*4112.912); }
void fragment(){
	vec2 at=vec2((UV.x-.5)*96.,(1.-UV.y)*34.-30.);
	float y=at.y+.069*sin(2.*at.x)-.134*cos(at.x*.931);
	float x=at.x+1.842*clock;
	float bank=smoothstep(1.45,3.205,-y);
	vec3 ink=mix(vec3(.364,.097,.18),vec3(.041,.017,.061),bank);
	ink+=vec3(.059,.019,.024)*sin(at.x*.78+sin(at.x*.6)+y);
	float water=smoothstep(3.5,4.1,-at.y);
	float ripples=cos(at.y*53.+1.89*sin(at.y*13.+.21*at.x+clock)+.618*cos(5.4*x+1.97*clock+.34*at.y))*water;
	float unit=2.*x+ripples*.196;
	float shine=n(floor(unit));
	float marker=abs(fract(unit)-.5);
	float crown=1.-smoothstep(.036,.071,abs(y+3.106+.148*n(floor(unit))));
	float wake=water*exp( .943*(y+3.231))*max(.0,.414+.619*ripples);
	float lights=(crown+wake)*smoothstep(.37,.75,shine)*(1.-smoothstep(.0,.129+water*.225,marker));
	ink=mix(ink,vec3(.069,.035,.102)+.0099*ripples,water)+vec3(2.154,1.027,.338)*lights;
	float span=abs(fract(x*.215)-.5);
	float arch=1.-smoothstep(.015,.046,abs(y+3.04+5.*span*span));
	// Keep the reflected row anchored to the pier rather than scrolling
	// along with the travelling lights on the far bank.
	float fx=at.x+1.905+ripples*.049;
	float row=abs(fract(fx/1.254+.5)-.5);
	float glow=(1.-smoothstep(.009,.158,row))*exp(-abs(y+4.4)*.673);
	float edge=1.-smoothstep(5.13,5.76,abs(fx));
	float spark=clamp(.45+.49*ripples,0.,1.);
	ink+=vec3(1.07,.441,.148)*edge*water*glow*spark;
	ALBEDO=ink+vec3(.27,.097,.03)*arch;
	ALPHA=smoothstep(.052,2.792,-y);
}