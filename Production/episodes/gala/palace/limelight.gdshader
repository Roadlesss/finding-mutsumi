shader_type spatial;
render_mode cull_back,unshaded,shadows_disabled;
uniform sampler2D river:source_color,repeat_disable,filter_linear_mipmap;
varying vec3 local;
varying vec3 hit;
void vertex(){
	local=VERTEX;
	hit=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 xy=normalize(local).xy;
	vec2 ray=normalize(hit-CAMERA_POSITION_WORLD).xy;
	vec2 uv=vec2(.653,.286)+(xy*.78+ray*.37)*vec2(.274,-.357);
	float r=length(xy);
	vec3 town=texture(river,clamp(uv,vec2(.007,.005),vec2(.986,.993))).rgb;
	vec2 off=uv-vec2(.672,.125);
	float spread=exp(-14.*length(off*vec2(1.78,1.)));
	float inner=1.-smoothstep(.42,1.002,r);
	vec3 ambient=mix(vec3(.027,.03,.109),vec3(.054,.021,.035),smoothstep(.25,.84,uv.y));
	vec3 scene=town*vec3(.827,.714,.819)+spread*vec3(.124,.184,.219);
	// A gilded recess catches the real lantern spill at grazing angles.
	vec3 c=mix(ambient*.3,scene,inner*.76+.21);
	c+=vec3(.09,.041,.015)*exp(-114.*abs(r-.923));
	ALBEDO=c+mix(vec3(.016,.021,.041),vec3(.008,.009,.012),r);
}