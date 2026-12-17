shader_type spatial;
stencil_mode write, compare_always, 7;
render_mode unshaded, cull_disabled, depth_draw_opaque;

// Artist-controlled ramp. Incoming actor colours are linear glTF values.
uniform sampler2D cotton : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int region = 0;
uniform bool violet;
uniform vec3 window_light = vec3(-0.47,0.71,0.58);
uniform vec3 gel : source_color = vec3(1.0);
uniform float stage_fill : hint_range(0.0,2.0) = 1.0;
uniform float vanish : hint_range(0.0,1.0) = 0.0;
varying vec3 geo;
varying vec3 n;
varying vec3 actorn;
varying vec3 stem;

void vertex() {
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	geo=VERTEX;
	actorn=NORMAL;
	stem=COLOR.rgb;
}

float hinge(float x,float cutoff,float softness) {
	float band=softness+min(.10, fwidth(x)*.45);
	return smoothstep(cutoff-band,cutoff+band,x);
}

#include "res://actors/weave.gdshaderinc"
#include "res://actors/facial_ink.gdshaderinc"

void fragment(){
	if(vanish>0.001) {
		float ink=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.067112,.005837))));
		if(ink<vanish)discard;
	}
	vec3 lit=normalize(n);
	float sun=dot(lit,normalize(window_light));
	float facing=abs(dot(normalize(NORMAL),VIEW));
	float rim=1.-smoothstep(.02,.42,facing);
	vec3 pigment=stem;
	vec3 pattern=vec3(UV.x-.5,UV.y,UV2.x-.5)*1000.;
	if(region==0) {
		pigment=fabric(pigment,pattern,round(UV2.y*16.),normalize(NORMAL),VIEW,sun,violet);
	}else if(region==1) {
		float cut=hinge(sun,.143,.032);
		float fine=hinge(sun,.70,.045);
		vec3 shade=violet?vec3(.632,.595,.785):vec3(.64,.761,.786);
		pigment*=mix(shade,vec3(1.),cut)+.043*fine;
		float edge=pow(rim,2.8)*smoothstep(-.08,.55,lit.y);
		float crest=smoothstep(.485,.71,UV2.y);
		float trough=1.-smoothstep(.31,.5,UV2.y);
		float shine=pow(max(0.,dot(normalize(vec3(-.47,.57,.56)),lit)),10.);
		shine*=crest*.31+.074;
		pigment*=1.-.164*trough;
		pigment+=edge*(violet?.13:.089);
		pigment=mix(pigment,violet?vec3(.787,.687,.91):vec3(1.,1.,.923),shine);
	}else if(region==5){
		pigment*=expressions(UV,violet);
	}else if(region==6){
		pigment*=mix(vec3(.98,.88,.91),vec3(1.),smoothstep(-.73,.38,sun));
	}else if(region==2){
		float shadow=.65+.35*hinge(sun,-.54,.18);
		pigment*=mix(vec3(.92,.66,.69),vec3(1.),shadow);
		pigment*=mix(vec3(1.),vec3(.974,.946,.95),rim);
	}else if(region==3){
		pigment*=vec3(1.,1.013,1.017);
	}else{
		float cut=hinge(sun,-.08,.085);
		float top=hinge(sun,.53,.08);
		vec3 dye=mix(vec3(.73,.7,.778),vec3(1.),cut);
		pigment*=dye*(.99+.041*top)*mix(1.,.947,rim);
	}
	ALBEDO=pigment*mix(vec3(1.),gel,region==3?.49:.86)*stage_fill;
}
