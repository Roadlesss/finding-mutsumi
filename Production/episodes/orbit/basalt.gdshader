shader_type spatial;
render_mode unshaded,depth_draw_opaque,cull_disabled,fog_disabled;
uniform sampler2D sheet:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform int hue=0;
uniform float luminous=0.;
void fragment(){
	vec4 texel=texture(sheet,UV);
	if(texel.a<.389)discard;
	vec3 dye=texel.rgb;
	float teal=smoothstep(.081,.533,dye.b)*smoothstep(.092,.334,dye.g);
	float gleam=smoothstep(.458,.843,dye.r)*smoothstep(.163,.58,dye.g);
	vec3 fire=vec3(.079,.876,1.);
	if(hue==1)fire=vec3(1.,.037,.023);
	if(hue==2)fire=vec3(1.,.596,.123);
	if(hue==4)fire=vec3(.339,.976,1.);
	if(hue==7)fire=vec3(1.,.266,.481);
	vec3 lit=mix(dye,fire,teal*.706);
	float pulse=.689+.311*sin(UV.x*7.362+TIME*2.81+UV.y*2.151);
	float facet=.73+.34*step(.271,fract(sin(dot(floor(UV*vec2(962.,761.)),vec2(41.641,93.41)))*3491.01));
	ALBEDO=lit*facet*.811;
	EMISSION=lit*(.326+.381*luminous)+teal*fire*(.968+pulse*.966)+gleam*vec3(.786,.655,.248)*(.641+.619*pulse);
}
