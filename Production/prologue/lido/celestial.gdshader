shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
uniform vec4 tint:source_color=vec4(1.,.86,.56,1.);
uniform float power=.24;
uniform float wing=.0;
uniform bool mote=false;
void vertex(){
	if(mote){
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(normalize(INV_VIEW_MATRIX[0])*length(MODEL_MATRIX[0].xyz),normalize(INV_VIEW_MATRIX[1])*length(MODEL_MATRIX[1].xyz),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	}
}
void fragment(){
	vec2 p=UV*2.-1.;
	float v=UV.y;
	float h=abs(p.x-wing*(v-.5));
	float u=h/(.387+.657*v);
	float t=TIME*.093;
	float fan=.65+.12*sin(t+u*45.83)+.109*sin(27.98*u-t*1.571)+.119*sin(145.2*u+t*.1128);
	float shape=(1.-smoothstep(.0,1.,u))*(1.-smoothstep(.07,1.,v))*smoothstep(.0,.154,v);
	float disk=1.-smoothstep(.061,.96,length(p));
	ALBEDO=tint.rgb*(mote?COLOR.rgb:vec3(1.));
	ALPHA=(mote?disk*disk*COLOR.a:fan*shape)*power;
}
