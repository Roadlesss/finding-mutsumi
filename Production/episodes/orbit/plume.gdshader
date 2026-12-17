shader_type spatial;
render_mode cull_disabled,blend_mix,unshaded,depth_draw_never;
uniform float layer=0.;
varying vec3 plume;
void vertex(){
	plume=VERTEX;
	float flood=smoothstep(.14,2.63,-plume.z);
	float wave=sin(plume.z*13.713+TIME*31.+plume.x*4.6);
	VERTEX.xy*=1.+flood*(.067+.137*wave);
	VERTEX.z*=.987+.041*sin(TIME*19.1);
}
void fragment(){
	float along=clamp(-plume.z*.292,0.,1.);
	float heat=clamp(1.-along,0.,1.);
	float edge=1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	float flow=.782+.171*sin(TIME*25.+plume.z*13.01+sin(plume.x*22.+plume.y*4.));
	float filaments=.583+.413*pow(max(.0,cos(atan(plume.x+.001,plume.y+.001)*13.+3.215*along)),2.);
	vec3 cold=vec3(.004,.011,.772);
	vec3 beam=vec3(.007,.116,1.47);
	vec3 hotter=vec3(.086,.493,1.41);
	vec3 fuel=mix(cold,beam,heat*.78);
	fuel=mix(fuel,hotter,heat*heat*(.226+.665*layer));
	ALBEDO=fuel*.231;
	EMISSION=fuel*(.882+.871*heat+1.22*filaments)*flow;
	ALPHA=clamp((.394+.312*layer+.581*edge)*(.34+.76*heat)*(1.-smoothstep(.667,.981,along)),.0,1.);
}
