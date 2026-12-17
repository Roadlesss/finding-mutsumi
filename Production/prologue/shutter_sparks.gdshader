shader_type canvas_item;
render_mode unshaded;
uniform float exposed=0.;
uniform float wind=0.;
uniform float aperture=0.;
uniform float wet=0.;
uniform float roll=0.;
float random(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));}
float strip(vec2 p){
	float band=smoothstep(.472,.479,abs(p.x));
	vec2 box=abs(vec2(abs(p.x)-.483,fract(p.y*20.+wind)*.025-.0125));
	vec2 shape=box-vec2(.0069,.0073);
	float slit=1.-smoothstep(-.001,.0007,length(max(shape,0.))+min(max(shape.x,shape.y),0.)-.0017);
	return band*(1.-slit);
}
void fragment(){
	vec2 centered=UV-.5;
	vec2 xy=centered*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	float grain=random(floor(UV/SCREEN_PIXEL_SIZE)+floor(TIME*25.));
	float d=length(xy);
	float a=atan(xy.x,xy.y);
	float p=.158+.013*sin(6.*a+TIME*2.6)+.017*cos(13.*a-4.1*TIME);
	float ring=exp(-abs(d-p-.896*aperture)*58.);
	float ring2=exp(-abs(d-.048-.794*aperture)*85.);
	float rays=pow(max(.0,sin(a*31.+cos(4.*TIME+a*4.)*3.)),14.)+.732*pow(max(.0,sin(a*67.-2.*TIME)),18.);
	float rim=smoothstep(.258,.871,d);
	float border=strip(centered);
	float gate=smoothstep(.0,.91,exposed);
	float tail=smoothstep(.57,1.,wind);
	float dry=aperture*(1.-smoothstep(.592,.985,aperture));
	vec3 light=mix(vec3(1.,.72,.236),vec3(.368,.902,1.),smoothstep(.327,.804,wind));
	vec3 rgb=mix(vec3(.066,.037,.035),light,min(1.,.79+.27*grain));
	float alpha=gate*(rim*(.21+.21*grain+tail*rays)+dry*(ring+ring2)*.773);
	rgb=mix(rgb,vec3(.061,.044,.047),border);
	alpha+=border*.93*gate;
	float stamp=1.-smoothstep(.0,.009,abs(abs(centered.x)-.467));
	rgb=mix(rgb,light,.57*stamp);
	alpha+=.61*stamp*gate;
	float surf=smoothstep(.016,.189,wet-.075*grain+.086*cos(3.*a+roll)-d*.739);
	rgb=mix(rgb,vec3(.67,.943,.994),surf);
	COLOR=vec4(rgb,clamp(alpha+surf,.0,.961));
}
