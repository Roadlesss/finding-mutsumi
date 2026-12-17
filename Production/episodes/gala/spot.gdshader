shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
uniform vec3 hue : source_color;
uniform float time;
uniform float gain=1.;
varying float height;
varying vec3 bp;
void vertex(){
	height=VERTEX.y+.5;
	bp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float f=abs(dot(NORMAL,VIEW));
	float feather=smoothstep(.0,.525,f);
	float profile=mix(.671,1.151,height)*smoothstep(.0,.069,height)*(1.-smoothstep(.941,1.,height));
	float rays=.847+.088*sin(UV.x*194.778+.2*time)+.062*sin(UV.x*69.115-.32*time);
	float mist=.811+.105*sin(dot(bp,vec3(1.184,.673,.245))+time*.62);
	float lens=smoothstep(.09,1.251,length(VERTEX));
	ALBEDO=hue;
	ALPHA=.114*gain*profile*feather*mist*lens*rays;
}
