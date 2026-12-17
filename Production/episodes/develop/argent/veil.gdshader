shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec4 hue:source_color=vec4(1.,.17,.12,1.);
uniform float strength=.23;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float dust=fract(52.982*fract(.06711056*FRAGCOORD.x+.00583715*FRAGCOORD.y));
	float f=smoothstep(-.57,.46,local.y);
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	ALBEDO=hue.rgb;
	ALPHA=(.371+.58*f)*pow(abs(dot(n,VIEW)),1.87)*strength*(.866+.271*dust);
}
