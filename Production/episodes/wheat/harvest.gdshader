shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_schlick_ggx;
uniform sampler2D grain:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D ridge:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D hairs:filter_linear_mipmap,repeat_enable;
varying vec2 silks;
uniform vec4 honey:source_color;
uniform float straw = 1.;
uniform float travel = 0.;
uniform float exposure = 1.;
uniform float breeze = 1.;
varying float tip;
varying float seed;
varying float crest;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	p.z-=travel;
	silks=vec2(p.x*3.071+p.z*1.93,VERTEX.y*.862+p.z*.35);
	vec2 uv=p.xz*vec2(.73,.31);
	float t=TIME*breeze;
	seed=sin(uv.y*3.6+5.43*uv.x)*.135+.231*sin(uv.x*.67+uv.y*.91);
	float surge=sin(.85*uv.y+.41*uv.x-t*1.65)+.45*cos(uv.y*1.47+uv.x*.71-t*2.43);
	float chop=sin(uv.x*6.6+uv.y*5.8-4.19*t);
	crest=.52+.43*surge;
	tip=clamp(VERTEX.y*.91,0.,1.16);
	vec3 wind=vec3(.05+.163*surge+.032*chop,-.026*abs(surge),.078*cos(t*1.76+seed+.83*uv.y));
	VERTEX+=transpose(mat3(MODEL_MATRIX))*wind*tip*tip;
}
void fragment(){
	float shade=clamp(.23+tip*.94+seed*.52,.12,1.);
	vec3 gold=mix(honey.rgb*vec3(.61,.43,.21),honey.rgb*vec3(1.05,.93,.61),shade);
	vec3 dye=mix(honey.rgb*shade,gold,straw);
	float fibres=texture(grain,silks).b;
	vec2 stem=texture(ridge,silks).rg*2.-1.;
	float graininess=texture(hairs,silks).r;
	ALBEDO=dye*(.75+crest*.41)*exposure*(.812+fibres*.547);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(stem*.291,-.062*stem.x));
	AO=mix(.492,1.,min(1.,tip))*(.946+.061*fibres);
	AO_LIGHT_AFFECT=.276;
	BACKLIGHT=ALBEDO*vec3(1.11,.914,.52)*(.26+tip*.34);
	EMISSION=ALBEDO*(.08+.17*tip*crest);
	ROUGHNESS=clamp(.289+graininess*.591,.47,.974);
	RIM=.63;RIM_TINT=.61;
}
