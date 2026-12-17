shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,shadows_disabled;
uniform sampler2D banks:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 point;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 sight=normalize(point-CAMERA_POSITION_WORLD);
	// One continuous view of the riverbank. The west-facing bays see the
	// clock and east-facing bays see the crescent. Neither is tiled.
	float rise=atan(sight.y,length(sight.xz));
	vec2 axis=normalize(vec2(sight.x,sight.z+(CAMERA_POSITION_WORLD.z+82.)*.00314));
	float u=axis.x<.0?.25-.25*axis.y:.75+.25*axis.y;
	float v=.638-rise*.687;
	vec2 q=vec2(u,clamp(v,.002,.99));
	vec3 sky=texture(banks,q).rgb;
	float shine=dot(sky,vec3(.237,.614,.149));
	vec3 haze=textureLod(banks,q,3.23).rgb;
	vec3 bloom=textureLod(banks,q,4.14).rgb;
	sky=mix(sky,haze,.057)+bloom*.044;
	sky+=pow(shine,1.46)*vec3(.284,.186,.082);
	sky=mix(vec3(.005,.007,.042),sky,smoothstep(-.102,.163,v));
	sky=mix(sky,vec3(.005,.006,.027),smoothstep(.956,1.26,v));
	ALBEDO=sky*vec3(.783,.757,.918)+vec3(.003,.004,.014);
}
