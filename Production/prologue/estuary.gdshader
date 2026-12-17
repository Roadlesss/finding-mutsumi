shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_opaque,shadows_disabled;
uniform vec3 sun;
uniform bool water=false;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec2 p){return fract(sin(dot(p,vec2(37.1,231.3)))*19471.85);}
float ripple(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec3 v=normalize(pos-CAMERA_POSITION_WORLD);
	vec3 ray=normalize(sun-CAMERA_POSITION_WORLD);
	float h=max(0.,v.y+.012);
	if(water){
		vec2 k=pos.xz*vec2(.44,2.47);
		float l=ripple(k+vec2(.09,-.53)*TIME);
		float s=ripple(k*2.96+vec2(-.33,.48)*TIME);
		float z=length(pos-CAMERA_POSITION_WORLD);
		float antialias=1.-smoothstep(28.,113.,z);
		float wave=mix(l,l*.64+s*.36,antialias);
		float edge=smoothstep(.55,.78,wave);
		vec3 col=mix(vec3(.026,.084,.174),vec3(.052,.23,.339),wave);
		col=mix(col,vec3(.443,.335,.429),smoothstep(12.,72.,z));
		float glint=abs(v.x-ray.x+(l-.5)*.078);
		col+=vec3(1.,.55,.261)*(.08+edge*3.1)*exp(-glint*16.);
		col+=vec3(.17,.18,.182)*smoothstep(.67,.84,wave)*antialias;
		ALBEDO=col;
	}else{
		float disk=length(ray-v);
		vec3 c=mix(vec3(1.9,.725,.315),vec3(.71,.439,.413),smoothstep(0.,.204,h));
		c=mix(c,vec3(.196,.317,.581),smoothstep(.105,.555,h));
		c=mix(c,vec3(.044,.095,.237),smoothstep(.43,.89,h));
		vec2 f=vec2(v.x+.013*TIME,v.y*4.7);
		float n=ripple(f*4.3)*.73+ripple(f*8.3)*.27;
		float strata=smoothstep(.46,.51,n)*smoothstep(.034,.09,h)*(1.-smoothstep(.39,.77,h));
		c=mix(c,vec3(1.74,.813,.43)*(.66+smoothstep(.64,.49,n)*.36),strata*.57);
		c+=vec3(2.8,1.45,.62)*exp(-disk*13.);
		c+=vec3(4.1,3.9,1.88)*(1.-smoothstep(.052,.0535,disk));
		if(v.y<-.04)c=mix(c,vec3(.18,.12,.20),smoothstep(.04,.07,-v.y));
		ALBEDO=c;
	}
}
