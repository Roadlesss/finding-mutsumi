shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_add, depth_draw_never, shadows_disabled;

// Warm light through the dust above each rescued object. Both surfaces use
// scene depth, so a closed wall, a body or a desk can hide the source.
uniform bool motes=false;
uniform float age=0.;
uniform float foot=0.;
varying float amplitude;
varying float tone;
void vertex(){
	vec3 eye=INV_VIEW_MATRIX[3].xyz-MODEL_MATRIX[3].xyz;
	float gap=length(eye);
	amplitude=smoothstep(.35,1.22,gap);
	tone=.0;
	if(motes){
		float phase=INSTANCE_CUSTOM.x*6.28318;
		float turn=phase+age*(.536+INSTANCE_CUSTOM.y*.53);
		float t=fract(INSTANCE_CUSTOM.z+age*(.122+.124*INSTANCE_CUSTOM.y));
		float radius=(.067+.215*INSTANCE_CUSTOM.w)*(.78+.234*sin(phase+t*5.644));
		float chord=sin(turn*2.64+phase*.731);
		amplitude*=smoothstep(.0,.166,t)*(1.-smoothstep(.666,1.,t))*(.49+.51*chord*chord);
		tone=INSTANCE_CUSTOM.y;
		vec2 v=VERTEX.xy*(.47+.87*INSTANCE_CUSTOM.w);
		VERTEX=INV_VIEW_MATRIX[0].xyz*v.x+INV_VIEW_MATRIX[1].xyz*v.y;
		VERTEX+=vec3(radius*sin(turn),foot+.061+t*2.172,radius*cos(turn));
	} else {
		vec3 tx=normalize(vec3(eye.z+.0001,0.,-eye.x));
		VERTEX=tx*VERTEX.x+vec3(.0,foot+VERTEX.y+1.146,.0);
	}
}
void fragment(){
	vec2 a=UV*2.-1.;
	if(motes){
		float r=length(a);
		float jewel=1.-smoothstep(.064,.378,r);
		float halo=1.-smoothstep(.0,.98,r);
		ALBEDO=mix(vec3(1.39,.421,.051),vec3(1.72,.833,.194),tone);
		ALPHA=amplitude*(jewel*.961+halo*halo*.433);
	} else {
		float h=1.-UV.y;
		float x=abs(a.x);
		float veil=(1.-smoothstep(.0,1.,x))*(1.-smoothstep(.273,1.,h));
		float line=exp(-x*(5.2+h*3.7))*(1.-smoothstep(.4,.972,h));
		float strays=.71+.29*sin(a.x*41.+h*.53+age*.37)*sin(a.x*24.-age*.67);
		float floor_glow=exp(-length(vec2(a.x*.652,h*6.4))*4.);
		ALBEDO=vec3(1.,.416,.074);
		ALPHA=amplitude*smoothstep(.0,.017,h)*(.066*veil+.079*line*strays+.232*floor_glow);
	}
}
