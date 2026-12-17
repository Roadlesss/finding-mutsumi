shader_type spatial;
render_mode cull_disabled, fog_disabled;
uniform sampler2D quarry:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 craft=vec3(0.);
uniform float submerged=.0;
uniform float sonar=-10.;
uniform float clock=.0;
varying vec3 world;
varying vec3 axis;
varying vec3 pigment;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	pigment=COLOR.rgb;
}
void fragment(){
	vec3 segment=craft+vec3(.0,.57,.0)-CAMERA_POSITION_WORLD;
	float t=dot(world-CAMERA_POSITION_WORLD,segment)/max(dot(segment,segment),.01);
	float xray=length(world-CAMERA_POSITION_WORLD-segment*t);
	// Peel the foreground roof back locally. No vanishing district behind it.
	if(t>.0 && t<.97 && world.y>craft.y+.33 && xray<1.89+.94*(1.-t)){
		discard;
	}
	vec3 n=FRONT_FACING?axis:-axis;
	float fill=.751+.253*step(-.166,dot(n,vec3(-.41,.84,-.22)))+.216*step(.773,n.y);
	vec3 tone=pigment*fill;
	float water=1.-smoothstep(-.504,.13,world.y);
	float range=distance(world,CAMERA_POSITION_WORLD)-.807*max(.0,CAMERA_POSITION_WORLD.y-15.);
	float line=1.-smoothstep(.0,.17,abs(world.y-.027*sin(world.x*2.+clock)));
	tone=mix(tone,tone*vec3(.286,.621,.872),water);
	tone+=vec3(.21,.33,.37)*line;
	vec2 a=world.xz+world.y*.677;
	float net=sin(a.x*1.5+clock*.65+sin(a.y*1.28+clock*.77))+
		cos(a.y*.791-clock*.72+sin(a.x*.83+clock*.617));
	float caustics=smoothstep(1.843,1.933,net)+.31*smoothstep(1.14,1.26,net);
	tone+=vec3(.04,.162,.173)*caustics*water;
	float scatter=smoothstep(.0,15.,-world.y);
	vec3 mist=mix(vec3(.824,.469,.401),mix(vec3(.012,.261,.346),vec3(.004,.026,.117),scatter),submerged);
	float haze=mix(smoothstep(23.,132.,range),smoothstep(7.,35.,range),submerged);
	tone=mix(tone,mist,min(.91,haze));
	float ripple=1.-smoothstep(.0,1.4,abs(length(world-craft)-sonar));
	vec3 face=step(vec3(.647),abs(n));
	vec2 uv=(face.x>.5?world.zy:(face.y>.5?world.xz:world.xy))*.256;
	uv+=vec2(.132,.216)*floor(dot(world,n)*.287);
	vec3 surface=texture(quarry,uv).rgb;
	float grit=texture(rough,uv).r;
	float focus=1.-smoothstep(19.,66.,range);
	vec2 stone=texture(grain,uv).rg-.5;
	vec3 warp=face.x>.5?vec3(.0,stone.y,stone.x):(face.y>.5?vec3(stone.x,.0,stone.y):vec3(stone,.0));
	float stone_y=dot(surface,vec3(.284,.622,.094));
	vec3 clay=tone*clamp(.861+.63*stone_y,.74,1.284);
	NORMAL=normalize(mat3(VIEW_MATRIX)*(n+warp*focus*.417));
	ALBEDO=clay*.813;
	ROUGHNESS=clamp(grit*(.844-water*.317),.29,.948);
	SPECULAR=.217;
	AO=clamp(.589+.34*stone_y+.17*smoothstep(-.731,.478,world.y),.389,.98);
	EMISSION=clay*(.32+.37*submerged)+vec3(.106,.386,.393)*ripple*submerged;
}
