shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 craft=vec3(.0);
uniform vec2 stern=vec2(.0,1.);
uniform float speed=.0;
uniform float clock=.0;
uniform float submerged=.0;
uniform float ping=.0;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float station(vec2 p){
	vec2 h=fract(p*vec2(.1324,.1994));
	h+=dot(h.yx,h.xy+17.314);
	return fract(h.x*h.y*1.16);
}
float pill(vec2 z,vec2 halfwide){
	vec2 d=abs(z)-halfwide;
	return length(max(d,vec2(.0)))+min(.0,max(d.x,d.y));
}
void fragment(){
	vec2 p=world.xz;
	vec2 q=p-craft.xz;
	vec3 ray=normalize(world-CAMERA_POSITION_WORLD);
	vec2 tile=vec2(p.x*.617+sin(p.y*1.3+clock)*.331,p.y*2.23+clock*.36);
	float n=station(floor(tile));
	float seam=sin(p.x*.39+clock*.816+1.8*cos(p.y*.38-clock*.76));
	float band=1.-smoothstep(.02,.051,abs(p.y*.15+n-18.*floor((p.y*.15+n)/18.)-8.539));
	vec3 top=mix(vec3(.013,.225,.377),vec3(.014,.539,.581),smoothstep(-.74,.882,seam*.4+sin(p.x*.232-p.y*.33)*.63));
	top*=.956+n*.108;
	float shade=min(pill(vec2(abs(p.x)-16.,p.y-15.25),vec2(5.,10.75)),pill(vec2(abs(p.x)-16.,p.y+16.25),vec2(5.,11.75)));
	shade=min(shade,pill(vec2(p.x,p.y-43.),vec2(6.46,2.)));
	float foam=1.-smoothstep(.023,.391,shade+.11*sin(clock*2.+p.y*4.01));
	top*=mix(.572,1.,smoothstep(.152,2.79,shade));
	float sparkle=smoothstep(.799,.964,n)*step(abs(fract(tile.y)-.5),.059)*step(abs(fract(tile.x)-.5),.293);
	vec3 glint=vec3(1.,.872,.629)*sparkle;
	float column=abs(ray.x*.638+ray.z*.41+(n-.5)*.186+seam*.046);
	float gold=(1.-smoothstep(.011,.184,column))*smoothstep(.17,.769,-ray.z);
	top+=gold*vec3(.63,.258,.112)*(.137+.257*step(.637,n))+.094*band;
	float trail=dot(q,stern);
	float side=abs(dot(q,vec2(stern.y,-stern.x)));
	float cortege=smoothstep(-.34,.91,trail)*(1.-smoothstep(2.,8.,trail));
	float whisker=1.-smoothstep(.11,.35,abs(side-1.-trail*.246-.069*sin(trail*1.867-clock*2.356)));
	float power=smoothstep(.022,.73,speed);
	float rush=smoothstep(.41,.86,sin(trail*3.129-clock*6.58))*(1.-smoothstep(.127,.786,side));
	float wash=cortege*(whisker+.32*rush)*power*(.41+.59*n);
	wash+=.31*(1.-smoothstep(.04,.16,abs(length(q)-1.31+.104*cos(clock*5.42))));
	float wave=1.-smoothstep(.04,.18,abs(length(q)-ping));
	vec3 upper=mix(top+glint,vec3(.889,1.14,1.083),clamp(foam*.63+wash+wave*.47,.0,1.));
	upper=mix(upper,vec3(.857,.491,.421),smoothstep(32.,119.,distance(world,CAMERA_POSITION_WORLD)-.963*max(.0,CAMERA_POSITION_WORLD.y-16.))*.729);
	float glare=(1.-smoothstep(.0,.263,abs(ray.y-.85)));
	vec3 underside=mix(vec3(.013,.217,.386),vec3(.186,.767,.768),glare+.03*n);
	ALBEDO=mix(upper,underside+glint*.23,submerged);
}
