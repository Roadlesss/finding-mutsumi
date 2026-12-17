shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never,shadows_disabled,fog_disabled;
uniform float seed;
uniform sampler2D depth_buf : hint_depth_texture,filter_nearest,repeat_disable;
varying float facing;
void vertex(){
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	vec3 forward=INV_VIEW_MATRIX[2].xyz;
	mat4 facing_cam=mat4(vec4(right*length(MODEL_MATRIX[0].xyz),0.),vec4(up*length(MODEL_MATRIX[1].xyz),0.),vec4(forward,0.),MODEL_MATRIX[3]);
	MODELVIEW_MATRIX=VIEW_MATRIX*facing_cam;
}
float hash(vec2 p){
	vec3 p3=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	p3+=dot(p3,p3.yzx+33.33);return fract((p3.x+p3.y)*p3.z);
}
float noise2(vec2 p){
	vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),f.x),f.y);
}
float cloud(vec2 p){
	float s=0.;
	mat2 rot=mat2(vec2(.80,.60),vec2(-.60,.80));
	float a=.52;
	for(int i=0;i<4;i++){
		s+=a*noise2(p);p=rot*p*2.025+1.11;a*=.486;
	}
	return s;
}
void fragment(){
	float depth=textureLod(depth_buf,SCREEN_UV,0.).r;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	vec2 d=(UV-.5)*2.;
	float t=TIME*.44+seed;
	vec2 st=vec2(d.x*2.6+t,d.y*1.93+.62*t);
	float mist=cloud(st+vec2(cloud(st*.9+seed),cloud(st*1.1-t))*1.71);
	float alpha=1.-smoothstep(.11,1.,dot(d,d)+.512*(mist-.41));
	float contact=smoothstep(.0,.275,VERTEX.z-back.z/back.w);
	float eye=smoothstep(.005,.42,-VERTEX.z);
	ALBEDO=mix(vec3(.27,.32,.467),vec3(.845,.804,.781),smoothstep(.182,.732,mist-.145*d.y));
	ALPHA=clamp((alpha*alpha)*smoothstep(.167,.660,mist)*.39*eye*contact,0.,.53);
}