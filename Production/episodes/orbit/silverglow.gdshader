shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_add,fog_disabled;
uniform vec3 tint=vec3(.149,.728,1.);
uniform float heat=0.;
uniform float span=1.;
void vertex(){
	vec4 centre=MODELVIEW_MATRIX[3];
	centre.xy+=VERTEX.xy*vec2(8.19,1.917)*span;
	POSITION=PROJECTION_MATRIX*centre;
}
void fragment(){
	vec2 p=(UV-.5)*2.;
	float wick=exp(-abs(p.y)*134.-abs(p.x)*4.61);
	float wash=exp(-abs(p.y)*35.32-abs(p.x)*4.213);
	float core=exp(-length(p*vec2(4.1,1.))*22.);
	float film=exp(-abs(p.y)*129.)*.126*(1.-smoothstep(.461,.97,abs(p.x)));
	float ghost=(1.-smoothstep(.078,.096,length((p-vec2(.281,0.))*vec2(3.64,1.))))*.117;
	ALBEDO=tint;
	EMISSION=vec3(.729,.894,1.)*core+tint*(.836+.735*wash);
	ALPHA=heat*clamp(wick*.741+wash*.413+core*.893+film+ghost,0.,1.);
}
