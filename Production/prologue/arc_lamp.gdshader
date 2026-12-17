shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float strength=.107;
uniform vec4 tint:source_color=vec4(1.,.78,.43,1.);
varying float longitudinal;
void vertex(){
	longitudinal=1.-UV.y;
}
void fragment(){
	float s=clamp(longitudinal,0.,1.);
	float fan=.45+.17*sin(UV.x*94.24+TIME*.325)+.13*cos(UV.x*62.83185);
	float falloff=(1.-smoothstep(.12,.992,s))*exp(-s*2.1);
	float angle=1.-.517*abs(dot(VIEW,normalize(NORMAL)));
	ALBEDO=tint.rgb*1.49;
	ALPHA=falloff*angle*strength*(.638+fan);
}
