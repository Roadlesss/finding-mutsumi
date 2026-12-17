shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, fog_disabled;
uniform float progress=1.0;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec3 ray=normalize(world-CAMERA_POSITION_WORLD);
	float horizon=ray.y;
	vec3 night=mix(vec3(.26,.081,.19),vec3(.016,.022,.1),smoothstep(-.24,.28,horizon));
	vec3 dawn=mix(vec3(1.4,.551,.305),vec3(.341,.099,.214),smoothstep(-.047,.245,horizon));
	dawn=mix(dawn,vec3(.043,.065,.237),smoothstep(.093,.549,horizon));
	vec3 base=mix(night,dawn,progress);
	float x=atan(ray.x,-ray.z);
	for(int j=0;j<5;j++){
		float k=float(j);
		float high=.042+k*.057+.009*sin(x*6.23+k*1.173);
		float span=mod(x*.73+TIME*.00091+k*.417,1.26);
		float width=.011*max(0.,1.-pow(abs(span-.981)/.275,2.));
		width+=.017*max(0.,1.-pow(abs(span-.899)/.131,2.));
		width+=.037*max(0.,1.-pow(abs(span-.989)/.112,2.));
		float mask=smoothstep(high-.0007,high,horizon)*(1.-smoothstep(high+width-.0006,high+width,horizon));
		vec3 shade=mix(vec3(.527,.173,.313),vec3(1.724,.661,.409),1.-smoothstep(high,high+.016,horizon));
		base=mix(base,shade,mask*(.22+.55*progress));
	}
	ALBEDO=base;
}
