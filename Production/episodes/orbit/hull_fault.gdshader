shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,unshaded,shadows_disabled,fog_disabled;

uniform sampler2D turbulent : filter_linear_mipmap,repeat_enable;
uniform sampler2D fire : filter_linear_mipmap,repeat_disable;
uniform float clock_phase=0.0;
uniform float strength=1.0;
uniform float lift=0.0;
uniform float shrink=1.0;
instance uniform float seed=0.0;

void vertex(){
	vec3 center=(MODELVIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz;
	VERTEX=VERTEX*shrink+vec3(0.,lift,0.);
	MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),vec4(center,1.));
}

void fragment(){
	float t=clock_phase+seed;
	vec2 p=UV*2.-1.;
	float h=1.-UV.y;
	float a=texture(turbulent,UV*1.317+vec2(-t*.173,t*.529)).a;
	float b=texture(turbulent,UV*2.538+vec2(t*.121,t*1.114)).a;
	float c=texture(turbulent,UV*.824+vec2(t*.141,t*.261)).a;
	float plume=.219*a+.293*b+.413*c;
	vec2 v=p;
	v.x+=.774*(plume-.253)*h+.113*sin(t*6.34+p.y*4.36)*h+h*.238;
	v.y+=.27*a+.14*b;
	float lobe=texture(fire,v*.551+.5).a;
	float d=1.-length(v*vec2(1.+.61*h,.889)+vec2(0.,-.161));
	float burn=clamp(lobe*(.902-.644*plume)+max(0.,d-.218)*(.321-.367*plume)-.028,0.,1.);
	float inner=smoothstep(.123,.878,burn);
	float edges=(1.-smoothstep(.726,.984,abs(p.x)))*(1.-smoothstep(.688,.975,abs(p.y)));
	float rise=smoothstep(.18,.511,UV.y);
	vec3 warm=mix(vec3(.54,.022,.001),vec3(2.547,.261,.011),smoothstep(.23,.64,burn));
	warm=mix(warm,vec3(4.91,1.986,.279),smoothstep(.676,.966,burn));
	ALBEDO=warm*strength*(.756+.281*rise);
	ALPHA=edges*smoothstep(.087,.467,burn)*(.859+.141*inner);
}
