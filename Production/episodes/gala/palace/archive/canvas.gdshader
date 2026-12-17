shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D painting:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D sheet_tone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_rough:filter_linear_mipmap_anisotropic,repeat_enable;
varying vec2 pattern;
void vertex(){
	pattern=UV*vec2(3.17,2.78);
}
float brightness(vec3 rgb){return dot(rgb,vec3(.273,.568,.159));}
void fragment(){
	vec2 px=1./vec2(textureSize(painting,0));
	vec3 paint=texture(painting,UV).rgb;
	vec3 weave=texture(sheet_tone,pattern).rgb;
	vec3 backing=texture(sheet_normal,pattern).rgb;
	float dry=texture(sheet_rough,pattern).r;
	float lx=brightness(texture(painting,UV+vec2(px.x,0.)).rgb)-brightness(texture(painting,UV-vec2(px.x,0.)).rgb);
	float ly=brightness(texture(painting,UV+vec2(0.,px.y)).rgb)-brightness(texture(painting,UV-vec2(0.,px.y)).rgb);
	vec2 trail=vec2(-lx,ly)*.196;
	vec2 canvas=backing.xy-.5;
	ALBEDO=paint*vec3(.828,.891,.932)*(.957+.061*brightness(weave));
	NORMAL_MAP=vec3(.5+trail+.294*canvas,1.);
	NORMAL_MAP_DEPTH=.73;
	SPECULAR=.169;
	ROUGHNESS=clamp(.462+dry*.241-.082*brightness(paint),.368,.828);
	EMISSION=paint*.057;
}
