shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float wash=.06;
uniform vec3 pigment:source_color=vec3(.51,.88,.94);
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 n=normalize(NORMAL);
	float glint=pow(1.-abs(dot(VIEW,n)),3.);
	float strip=world.y-.327*world.x-.515*world.z-.18*VIEW.x;
	float band=fract(.61*strip);
	float diagonal=(1.-smoothstep(.05,.094,abs(band-.21)))+.77*(1.-smoothstep(.006,.019,abs(band-.112)));
	ALBEDO=pigment+vec3(.143*diagonal);
	ALPHA=wash+.239*glint+.042*diagonal;
}
