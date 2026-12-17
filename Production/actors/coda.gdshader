shader_type spatial;
stencil_mode write, compare_always, 7;
render_mode unshaded;

uniform vec3 pigment : source_color;
uniform int finish = 0;
uniform float pulse = 0.;
varying vec3 mm;

void vertex() { mm=VERTEX; }
void fragment(){
	vec3 n=normalize(NORMAL);
	float k=dot(n,normalize(vec3(-.37,.79,.54)));
	float rim=pow(1.-abs(dot(VIEW,n)),3.);
	float light=.47+.25*smoothstep(-.5,.14,k)+.29*smoothstep(.13,.48,k);
	vec3 base=pigment*light;
	if(finish==1){
		vec3 r=reflect(-VIEW,n);
		float card=smoothstep(.53,.69,sin(r.x*6.-r.y*3.8));
		base*=.9+.14*card;
		base+=vec3(1.,.93,.86)*(.24*rim+.14*card);
	} else if(finish==2){
		vec2 p=vec2(-mm.x,mm.y-184.);
		float d=length(p/vec2(1.04,1.));
		float cone=1.-smoothstep(112.,119.,d);
		float surround=1.-smoothstep(2.,4.,abs(d-92.));
		vec2 grid=vec2(p.x+p.y,p.x-p.y)*1.185;
		float crossed=sin(grid.x)*sin(grid.y)*.5+.5;
		float textile=mix(.5,crossed,1.-smoothstep(.63,3.1,length(fwidth(grid))));
		base=mix(vec3(.021,.046,.066),vec3(.118,.151,.129),.28*textile+.11);
		base*=1.-.44*cone+.61*surround;
		base+=vec3(.17,.11,.042)*pow(textile,4.);
	} else if(finish==3){
		base+=vec3(.018,.021,.024)*rim;
	} else if(finish==4){
		base=mix(vec3(.22,.027,.009),vec3(1.,.45,.055),.16+.84*pulse);
	} else if(finish==5){
		base=pigment;
	}
	ALBEDO=base;
}
