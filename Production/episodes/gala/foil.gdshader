shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,fog_disabled,shadows_disabled;

uniform float age=0.;
uniform float strength=1.;
varying float heat;
void vertex(){
	vec2 radial=VERTEX.xy;
	float reach=VERTEX.z;
	float speed=max(.0,age-.017*UV2.y);
	float head=.062+reach*(1.-exp(-speed*19.));
	float tail=.012+reach*(1.-exp(-speed*9.2));
	float edge=mix(tail,head,UV.y);
	float width0=UV.x*(.026-.015*UV2.x)*(1.-smoothstep(.027,.168,age));
	heat=UV2.x;
	VERTEX=vec3(radial*edge+vec2(-radial.y,radial.x)*width0,reach*speed*.71);
	VERTEX.y-=3.8*speed*speed;
}
void fragment(){
	vec3 gold=vec3(2.62,1.131,.207);
	vec3 frost=vec3(1.03,1.77,2.14);
	float decay=1.-smoothstep(.035,.237-.052*heat,age);
	float wick=1.-.44*abs(UV.x);
	ALBEDO=mix(gold,frost,smoothstep(.514,.571,heat))+.73*wick;
	ALPHA=decay*strength*wick;
}
