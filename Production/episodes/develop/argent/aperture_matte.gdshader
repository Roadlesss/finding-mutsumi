shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, blend_mix;
// Expose colour only inside the actual developed volume. The depth test
// below is world-space; a sleeve or pursuing silhouette eclipses the torn
// print even when the camera is pitched steeply towards the floor.
uniform sampler2D cast_matte:hint_default_black,filter_linear,repeat_disable;
uniform sampler2D plate:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D wall:hint_depth_texture,filter_nearest,repeat_disable;
uniform mat4 dark_slide;
uniform float rescue=0.;
uniform vec4 gate=vec4(0.);
uniform float emerge=0.;
uniform float keepsake=0.;
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
float tooth(vec2 p){return fract(52.982*fract(.06711056*p.x+.00583715*p.y));}
float nick(float t){
	float a=floor(t);
	float f=fract(t);
	return mix(tooth(vec2(a,57.)),tooth(vec2(a+1.,57.)),f);
}
float tears(float t){
	return .062*(nick(t*5.47)-.5)+.037*(nick(t*23.7)-.5)+.022*(nick(t*83.)-.5)+.013*(nick(t*184.)-.5);
}
void fragment(){
	vec3 raw=textureLod(plate,SCREEN_UV,.0).rgb;
	float y=dot(raw,vec3(.266,.616,.118));
	float vermilion=smoothstep(.145,.601,raw.r-max(raw.g,raw.b)*2.72);
	vec3 stock=mix(vec3(y),vec3(min(raw.r,4.1),y*.028,y*.067),vermilion);
	if(gate.x>.0){
		float z=textureLod(wall,SCREEN_UV,.0).r;
		#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
			vec3 ndc=vec3(SCREEN_UV,z)*2.-1.;
		#else
			vec3 ndc=vec3(SCREEN_UV*2.-1.,z);
		#endif
		vec4 view=INV_PROJECTION_MATRIX*vec4(ndc,1.);
		vec4 frame=dark_slide*INV_VIEW_MATRIX*vec4(view.xyz/view.w,1.);
		vec3 pos=frame.xyz;
		// A ray intersects the near photograph and the true terrain depth.
		// A nearer hand, another page or the pursuer can occlude the aperture.
		vec3 eye=(dark_slide*INV_VIEW_MATRIX*vec4(.0,.0,.0,1.)).xyz;
		vec3 line=pos-eye;
		float at=(gate.z-.813-eye.z)/(line.z+.000001);
		vec3 card=eye+line*at;
		float sight=step(.0,at)*step(at,1.006)*smoothstep(.329,1.376,eye.z-(gate.z-.813));
		float stretch=gate.x*(.19+.924*emerge);
		float contour=card.x+.031*sin(card.y*6.1)+.159*(1.-emerge);
		float cap=2.923-.389*pow(min(1.,abs(contour)/(stretch+.001)),2.);
		float dy=min(card.y-.024,cap-card.y);
		float dx=stretch-abs(contour)-.014*card.y-.026*cos(card.y*3.417+sign(card.x)*1.421);
		float paper_x=dx+tears(card.y+3.3*sign(card.x))+.031*sin(card.y*9.637+sign(card.x)*5.119)+.092*(nick(card.y*1.29+sign(card.x)*31.)-.5);
		float paper_y=dy+tears(card.x+3.6*sign(card.y-1.3));
		float matte=min(paper_x,paper_y);
		matte=min(matte,emerge*4.416-length(card.xy-vec2(.013,1.024))-.34+tears(card.x*2.));
		float fibrous=tooth(floor(card.xy*267.));
		float seam=1.-smoothstep(.003,.017+.021*fibrous,abs(matte));
		float hair=1.-smoothstep(.001,.009,abs(matte-.051-tears(card.x+card.y*3.)));
		float scrape=step(.782,tooth(floor(card.xy*vec2(46.,134.))))*(1.-smoothstep(.017,.059,abs(matte)));
		float flash=smoothstep(.024,.254,emerge);
		float deckle=max(seam,max(hair*step(.67,fibrous),scrape))*sight*flash;
		float inside=smoothstep(-.004,.011,matte)*sight;
		vec2 ruler=pos.xz;
		float paper=tooth(floor(ruler*68.));
		float jigsaw=.021*sin(ruler.y*41.)+.013*sin(ruler.y*67.)+.023*paper;
		float x=abs(pos.x);
		float edge=gate.x-x+jigsaw;
		float foot=gate.z-abs(pos.z);
		float rise=pos.y-gate.w;
		// Give the enlarger beside the lane its own narrow slot.
		float bound=gate.y>.0&&abs(pos.z+.49)<1.427?max(edge,gate.y-x):edge;
		float cut=min(min(foot,bound),min(3.12-rise,rise+.263));
		float pattern=.67*tooth(floor(ruler*21.))+.33*paper;
		float rip=emerge*9.46-3.97+pos.z+pattern*.42;
		float aperture=smoothstep(-.009,.024,min(cut,rip));
		float burnt=1.-smoothstep(.003,.052,abs(min(rip,min(foot,edge))));
		vec3 image=mix(vec3(y),raw,1.192);
		vec3 white=vec3(2.93,2.48,1.86)*(1.43-emerge*.73);
		if(rise<.089)image=mix(image,white,burnt*.84);
		stock=mix(stock,image,max(inside,aperture));
		stock=mix(stock,vec3(2.72,2.61,2.43),deckle*.939);
		float flake=max(.0,deckle*.67-inside*.61);
		stock+=vec3(.259,.207,.153)*flake;
		if(-view.z/view.w<.48){stock=vec3(y);}
	}
	if(keepsake>.0){
		float dz=textureLod(wall,SCREEN_UV,.0).r;
		#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
			vec3 screen=vec3(SCREEN_UV,dz)*2.-1.;
		#else
			vec3 screen=vec3(SCREEN_UV*2.-1.,dz);
		#endif
		vec4 eye_point=INV_PROJECTION_MATRIX*vec4(screen,1.);
		vec3 world=(INV_VIEW_MATRIX*vec4(eye_point.xyz/eye_point.w,1.)).xyz;
		float reveal=max(1.-smoothstep(.003,.048,abs(world.z+36.021)),1.-smoothstep(.003,.018,abs(world.y-3.2545)));
		if(world.x>11.39 && world.x<15.23 && world.z< -34.59 && world.y>3.1)stock=mix(stock,raw,reveal*keepsake);
	}
	float person=smoothstep(.182,.926,textureLod(cast_matte,SCREEN_UV,.0).r);
	ALBEDO=mix(max(stock,vec3(.0)),raw,max(person,smoothstep(.0,.38,rescue)));
	ALPHA=1.;
}

