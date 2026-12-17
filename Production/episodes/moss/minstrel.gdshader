shader_type spatial;
stencil_mode write, compare_always, 7;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D silk:source_color,filter_nearest,repeat_disable;
uniform vec3 sun=vec3(1.426,1.442,1.338);
void fragment(){
	vec4 swatch=texture(silk,UV);
	if(swatch.a<.5)discard;
	ALBEDO=swatch.rgb*sun;
}
