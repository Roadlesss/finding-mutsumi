shader_type spatial;
stencil_mode write, compare_always, 7;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D tex: source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 base:source_color = vec4(1.);
uniform vec4 gel:source_color = vec4(1.);
uniform sampler2D weft: filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D thread_normal: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float weft_scale=0.;
uniform float weft_luma=.5;
uniform vec4 eye_dye:source_color=vec4(0.);
uniform bool tint;
uniform bool platinum;
uniform bool has_color;
uniform bool fitted_palm=false;
uniform int part;
uniform vec4 jaw_base : source_color = vec4(1.,.895,.815,1.);
uniform vec4 jaw_shade : source_color = vec4(1.,.835,.77,1.);
uniform float energy=1.;
uniform vec3 mouth;
uniform mat4 bind_head;
uniform vec2 acting;
uniform vec4 hand_contact = vec4(0.);
uniform vec4 finger_contact = vec4(0.);
float touch_falloff(vec3 p,vec4 spot){
   float d=distance(p,spot.xyz)/max(.0001,spot.w);
   return spot.w>0. ? (1.-smoothstep(.07,1.,d)) : 0.;
}
uniform vec4 crt_aperture=vec4(0.);

varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
uniform vec3 head_center = vec3(0.,1.46,0.);
// The neck and cheeks sample the same smooth cheek sphere. Carry the centre with the rig,
// so the contact shadow follows nods even in a mirrored viewport.
uniform int textile=0;
varying float lacquer;
varying float ribbon;
varying float skin_tone;

vec3 complexion(vec3 diffuse,vec3 d,bool face){
	float flesh=smoothstep(.38,.83,diffuse.r)*smoothstep(.17,.46,diffuse.g)*(1.-smoothstep(.03,.18,diffuse.g-diffuse.r));
	vec3 balanced=mix(diffuse,vec3(.91,.664,.594)+.88*(diffuse-vec3(.968,.815,.739)),.63*flesh);
	if(face){
		float ink=1.-smoothstep(.09,.78,dot(diffuse,vec3(.22,.68,.1)));
		balanced*=1.-.415*ink;
		float blush=exp(-pow(abs(d.y+.038)*47.,2.)-pow(abs(abs(d.x)-.049)*38.,2.));
		balanced.gb*=vec2(1.)-vec2(.20,.11)*blush*flesh;
	}
	// Unify the thin warm half-tones of the face, legs and hands. Leave the
	// inked eyelids, brows and iris highlights unchanged.
	float tone=flesh*smoothstep(.009,.073,diffuse.r-diffuse.b);
	vec3 peach=balanced*vec3(1.053,.937,.896);
	peach+=vec3(.018,.002,.002)*(1.-smoothstep(.46,.94,balanced.r));
	return max(mix(balanced,peach,tone),vec3(.001));
}
#include "res://actors/brocade.gdshaderinc"
void fragment(){
	// Clip the figure *in the glass plane* for oblique views and crouching.
	// Limbs crossing the plane really do live in the room on this side.
	if(crt_aperture.w>0.0 && world.z<crt_aperture.z){
		vec3 eye=CAMERA_POSITION_WORLD;
		if(eye.z<=crt_aperture.z) discard;
		vec2 glass=world.xy+(eye.xy-world.xy)*(crt_aperture.z-world.z)/max(.00001,eye.z-world.z);
		vec2 q=abs(glass-crt_aperture.xy)-vec2(.593,.397);
		if(length(max(q,vec2(0.)))>.086)discard;
	}
	vec4 al=texture(tex,UV)*base;
	if(has_color)al*=COLOR;
	if(al.a<0.4)discard;
	vec3 color=al.rgb;
	vec3 N=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	vec3 d=VERTEX-(VIEW_MATRIX*vec4(head_center,1.)).xyz;
	float bridge=part==8?1.:part==3?1.-smoothstep(.139,.236,length(d)):0.;
	vec3 orb=normalize(d*vec3(1.,.62,1.04)+vec3(0.,.036,.022));
	vec3 gnormal=normalize(mix(N,orb,.955*bridge));
	// A softly rounded neck avoids radial creases underneath the chin.
	if(part==3) {
		vec3 col=normalize(vec3(d.x*.75,.002,d.z*.75+.034)+vec3(0.,.006,.018));
		gnormal=normalize(mix(gnormal,col,bridge*.56*(1.-smoothstep(-.15,-.077,d.y))));
	}
	float occlusion=1.;
	float trim=1.;
	float wet=0.;
	float sweep=0.;
	float height=d.y;
	float view_edge=1.-max(0.,dot(gnormal,VIEW));
	if(part==8||part==3){
		vec3 diffuse=al.rgb;
		if(part==3){
			vec3 jaw=mix(jaw_base.rgb,jaw_shade.rgb,bridge*.28*(1.-smoothstep(-.173,-.102,d.y)));
			// Restore the subtle blush painted onto hands, knees and fingertips
			// as a relative tint on the actor's own sampled skin.
			vec3 pigment=diffuse/vec3(.966,.699,.648);
			diffuse=jaw*mix(vec3(1.),pigment,mix(.97,.23,bridge));
		}
		color=complexion(diffuse,d,part==8);
		occlusion*=1.-.21*bridge*smoothstep(.028,.093,d.y);
		occlusion*=1.-.164*bridge*(1.-smoothstep(-.151,-.088,d.y));
		color.gb*=vec2(1.)-vec2(.059,.041)*bridge*(1.-smoothstep(-.147,-.098,d.y));
		if(fitted_palm){
			float weight=clamp(UV.x,0.,1.);
			wet=clamp(UV.y,0.,1.);
			// The paired hand take carries a second, baked visibility channel.
			// It is empty on the stock open palm and all other costumes.
			float wrap=clamp(UV2.y,0.,1.);
			float print_shadow=clamp(UV2.x*1.65,0.,.83)*wrap;
			occlusion*=1.-print_shadow*.80;
			color*=mix(vec3(1.),vec3(.84,.705,.653),wrap);
			color*=mix(vec3(1.),vec3(.61,.41,.423),print_shadow);
			color*=mix(vec3(1.),vec3(1.054,.814,.794),wet*wrap);
			color*=mix(vec3(1.),vec3(.914,.74,.756),weight*pow(clamp(view_edge,0.,1.),1.35));
		}
		if(mouth.z>0. && abs(d.y)<.20){
			vec3 pt=(bind_head*vec4(world,1.)).xyz;
			vec2 f=vec2(pt.x,pt.y-mouth.x);
			float ratio=f.x/mouth.z;
			float gate=smoothstep(.042,.066,pt.z);
			// Mouth contours come from each face's actual moving lip geometry.
			// A second procedural curve separates from the lips when she smiles.
			float flare=exp(-pow(abs(pt.x+.001)*234.,2.)-pow(abs(pt.y-mouth.y+.003)*282.,2.));
			float tint_nose=exp(-pow(abs(pt.x)*139.,2.)-pow(abs(pt.y-mouth.y+.0031)*159.,2.));
			color=mix(color,vec3(.716,.244,.219),.32*tint_nose*gate);
			color+=vec3(.12,.092,.062)*flare*gate;
			if(abs(ratio)<1.20 && abs(f.y)<.014 && pt.z>.053){
				float pigment=smoothstep(.12,.26,al.r-al.g)*(1.-smoothstep(.32,.67,al.g));
				float shade=1.-smoothstep(.90,1.20,abs(ratio));
				color=mix(color,color*vec3(.69,.54,.57),pigment*shade*(1.-smoothstep(.010,.014,abs(f.y)))*(1.-.34*smoothstep(.0,.42,acting.y)));
			}
		}
	}else if(part==9||part==2){
		if(tint&&part==9){
			vec3 mint=mix(vec3(.33,.602,.443),vec3(.686,.883,.69),smoothstep(-.27,.05,height));
			color*=mint;
		}
		if(part==2&&tint)color*=vec3(.71,1.0,.77);
		if(part==2&&platinum)color*=vec3(1.35,1.30,1.36);
		if(part==9){
			float band=height+.075*abs(d.x)-.005*sin(116.*d.x);
			sweep=1.-smoothstep(.003,.014,abs(band-.075));
		}
		trim=.891;
	}else if(part==5){
		color=vec3(dot(al.rgb,vec3(.20,.72,.08)))*vec3(.955,.981,1.);
	}else if(part==7){
		color=vec3(1.,.997,.982);
	}else if(part==6){
		color=tint?al.rgb:al.rgb*vec3(.91,.89,1.18);
		if(eye_dye.a>.5){
			float l=dot(al.rgb,vec3(.47,.43,.10));
			vec3 detail=mix(vec3(.013,.005,.017),eye_dye.rgb*1.64,smoothstep(.02,.43,l));
			color=mix(detail,vec3(.996,.905,.81),smoothstep(.455,.966,l));
		}
	}else if(part==1){
		color=al.rgb*vec3(1.24,1.,.99);
		// The brow and lashes are in the face atlas. Keep their shade close to the hair roots.
		if(has_color && !tint && COLOR.g<.30 && COLOR.b>.39)
			color=vec3(.75,.56,.98)*dot(al.rgb,vec3(.28,.59,.13));
		float edge=smoothstep(.55,.83,1.-max(0.,dot(N,VIEW)));
		color*=mix(vec3(1.),vec3(.98,.86,.825),edge*.7);
	}else if(part==4){
		trim=1.15;
	}
	float brocade_rough=.79;
	float leaf_metal=0.;
	thread_gold=0.;
	cloth_gloss=0.;
	pile=0.;
	if(bolt>0){
		float sel=floor(UV2.x+.5);
		vec3 pin=vec3(UV.xy,UV2.x-sel);
		vec3 warp=dFdx(pin),pick=dFdy(pin);
		vec3 seam=abs(cross(warp,pick));
		seam/=max(1e-13,max(seam.x,max(seam.y,seam.z)));
		vec3 w=seam*seam*seam*seam;
		if(abs(sel-11.)<.1)w=vec3(.0,.0,1.);
		w/=max(1e-6,w.x+w.y+w.z);
		vec3 st=pin/max(.001,weft_scale);
		vec2 f=vec2(st.x,-st.y),s=vec2(st.z,-st.y),c=vec2(st.x,-st.z);
		vec3 thread=texture(weft,f).rgb*w.z+texture(weft,s).rgb*w.x+texture(weft,c).rgb*w.y;
		vec4 reliefs=texture(relief,f)*w.z+texture(relief,s)*w.x+texture(relief,c)*w.y;
		// Screen derivatives make a skinned cotangent frame even on pieces
		// imported without tangents (e.g. a pleated skirt or a shaped pocket).
		vec3 u=cross(dFdy(VERTEX),gnormal);
		vec3 v=cross(gnormal,dFdx(VERTEX));
		vec2 dx=vec2(warp.x*(w.z+w.y)+warp.z*w.x,-warp.y*(w.z+w.x)-warp.z*w.y);
		vec2 dy=vec2(pick.x*(w.z+w.y)+pick.z*w.x,-pick.y*(w.z+w.x)-pick.z*w.y);
		vec3 t=u*dx.x+v*dy.x, b=u*dx.y+v*dy.y;
		float inv=inversesqrt(max(1e-19,max(dot(t,t),dot(b,b))));
		vec2 weave=(reliefs.xy-.5)*2.;
		gnormal=normalize(gnormal+(t*weave.x-b*weave.y)*inv*(bolt>=13?.85:bolt==5?.82:.57));
		vec3 dye=thread/.742;
		color*=clamp(mix(vec3(1.),dye,bolt==13?1.86:bolt==14?1.42:bolt==15?1.45:bolt==2?1.85:bolt==4?1.52:bolt==5?1.23:bolt==9?1.38:bolt==7?1.41:bolt==8?1.34:1.1),vec3(.43),vec3(1.41));
		brocade_rough=reliefs.b;
		leaf_metal=reliefs.a;
		pile=bolt==3?.94:bolt==6?.69:bolt==5?.34:bolt==8?.39:0.;
		vec3 decoration=sew_finish(pin*1000.,sel);
		float threadline=decoration.x;
		float gold=decoration.y;
		if(decoration.z>.69)discard;
		color=mix(color,color*vec3(.47,.32,.27),decoration.z*.72);
		if(sel>1.5 && sel<4.5)color=mix(color,vec3(.984,.734,.645),threadline*.87);
		else if(sel>21.5 && sel<24.5){
			// Shell stitch dyed into the petal collar & cuff of the ivory blouse.
			float shade=smoothstep(.004,.46,UV2.y);
			float gather=smoothstep(.11,.84,abs(dot(NORMAL,normalize(vec3(.591,-.62,.411)))));
			vec3 warm=vec3(1.,.969,.913)-vec3(.033,.095,.115)*(.5*shade+.43*gather);
			color*=warm;
			if(sel<22.5){
				float cuff=1.-smoothstep(.935,1.08,pin.y);
				color*=1.-.045*cuff;
				color=mix(color,vec3(.694,.441,.387),threadline*.59);
			}
			else if(sel<23.5)color=mix(color,vec3(.988,.834,.646),threadline*.934);
			else color*=1.-vec3(.208,.289,.321)*threadline;
		}
		else color=mix(color,color*1.16+vec3(.116,.087,.051),threadline*.79);
		color=mix(color,vec3(.886,.527,.139),gold*.93);
		leaf_metal=mix(leaf_metal,.87,gold);
		brocade_rough=mix(brocade_rough,.28,gold);
		float deep=clamp((UV2.y-.015)*1.32,0.,1.);
		// Coloured occlusion and a gentle fall in value toward the hem.
		float calm=bolt==12?.54:bolt==11?.67:1.;
		float lightness=dot(color,vec3(.25,.63,.12));
		vec3 shade=mix(undertone,vec3(.72,.596,.693),smoothstep(.65,.94,lightness)*.51);
		float gradient=1.-smoothstep(.55,1.25,pin.y);
		color*=mix(vec3(1.),shade,calm*(.74*deep+.136*gradient));
		color*=1.038-.085*gradient;
		occlusion*=1.-.153*deep;
		if(sel>15.5 && sel<16.5){
			vec3 blue_fold=vec3(.734,.747,1.055);
			color*=mix(vec3(1.),blue_fold,deep*.46+smoothstep(.0,.59,.95-pin.y)*.436);
		}
		if(sel>13.5 && sel<14.5)brocade_rough=clamp(brocade_rough-.125*threadline,.53,1.);
		if(sel>20.5 && sel<21.5)color*=.52+threadline*.745;
		if(bolt==3)color+=vec3(.148,.023,.046)*pow(view_edge,2.)*(1.-deep);
		if(bolt==5)color*=clamp(.96+.16*(dye.r-.99),.80,1.09);
		if(bolt==4)color=mix(color,vec3(.94,.53,.52),.061);
		thread_gold=leaf_metal;
		cloth_gloss=clamp((.81-brocade_rough)*1.8,0.,1.);
	}else if(part==0 && weft_scale>0.){
		vec2 st=UV/weft_scale;
		vec3 fiber=texture(weft,st).rgb;
		vec2 twist=texture(thread_normal,st).rg-.5;
		float dye=dot(fiber,vec3(.27,.60,.13))/weft_luma;
		color*=clamp(1.+.66*(dye-1.),.852,1.134);
		if(dot(TANGENT,TANGENT)>.04){
			gnormal=normalize(gnormal+(TANGENT*twist.x+BINORMAL*twist.y)*.37);
		}
	}
	// A tiny amount of rouge follows the skinned mouth seam of the lightest
	// atlases. No additional mark is projected over an opening mouth.
	if(part==8&&UV2.x>.001&&mouth.z>0.){
		float fleck=smoothstep(.052,.901,UV2.x);
		color=mix(color,vec3(.113,.033,.052),fleck*(1.-smoothstep(.018,.33,acting.y)));
	}
	float contact=max(touch_falloff(world,hand_contact),touch_falloff(world,finger_contact));
	occlusion*=1.-.37*contact;
	color*=mix(vec3(1.),vec3(.957,.88,.91),contact);
	float skin=part==8||part==3?1.:0.;
	float eyes=part>=5&&part<=7?1.:0.;
	float hair=part==2||part==9?1.:0.;
	float silk=textile==1?.57:textile==2?.45:textile==3?.895:.768;
	float rough=hair>.5?.44:part==4?.236:skin>.5?mix(.74,.284,wet):eyes>.5?.406:silk;
	ROUGHNESS=bolt>0?brocade_rough:rough;
	METALLIC=bolt>0?leaf_metal:part==4?.62:0.;
	SPECULAR=bolt>=13?.072+cloth_gloss*.14:bolt>0?.18+cloth_gloss*.33:part==4?.6:eyes>.5?.093:skin>.5?.14+wet*.194:hair>.5?.28:textile==2?.30:.14;
	AO=occlusion;
	AO_LIGHT_AFFECT=.72;
	NORMAL=gnormal;
	// Use the director's gel only as a partial colour filter. Actual irradiance and
	// the edge glint come from lights in the world, including moving spotlights.
	vec3 stock=mix(vec3(1.),gel.rgb,.23+.162*clamp(1.-energy,0.,1.));
	float sensitivity=pow(clamp(energy,.044,1.17),.28);
	float density=skin>.5?.924:eyes>.5?.92:hair>.5?.993:.955;
	ALBEDO=color*trim*density*stock*sensitivity;
	lacquer=wet;
	ribbon=sweep;
	skin_tone=bridge;
}
void light(){
	bool hair=part==9||part==2;
	bool skin=part==8||part==3;
	bool eye=part>=5&&part<=7;
	float turn=dot(NORMAL,LIGHT);
	float wrap=skin?.36:eye?.39:hair?.206:.135;
	float diffuse=max((turn+wrap)/(1.+wrap),0.);
	float high=smoothstep(skin?-.24:-.083,skin?.24:.075,turn);
	float bands=mix(.185+.615*high+.20*diffuse,diffuse,skin?.54:hair?.478:.602);
	float blur=mix(bands,.34+.35*high+.31*diffuse,skin_tone);
	vec3 tone=mix(skin?vec3(.98,.743,.79):vec3(.735,.681,.876),vec3(1.),high);
	float a=ATTENUATION;
	if(LIGHT_IS_DIRECTIONAL && skin){
		// Preserve the cast silhouette and soften only the penumbra on skin.
		a=mix(a, .079+.921*smoothstep(-.204,1.164,a),.45+.30*skin_tone);
		tone*=mix(vec3(1.071,.975,.934),vec3(1.),smoothstep(.28,.83,a));
	}
	vec3 flux=LIGHT_COLOR*(a/PI);
	float lum=max(max(flux.r,flux.g),flux.b);
	flux/=1.+(LIGHT_IS_DIRECTIONAL?.13:.253)*lum;
	float horizon=clamp(dot(NORMAL,VIEW),0.,1.);
	float edge=smoothstep(.52,.95,1.-horizon)*smoothstep(-.385,.66,turn);
	vec3 h=normalize(LIGHT+VIEW);
	float gleam=max(0.,dot(h,NORMAL));
	float specular=0.;
	if(hair){
		specular=.067*pow(gleam,41.)+.074*ribbon*smoothstep(.04,.82,turn);
	}else if(part==4){
		specular=.76*pow(gleam,79.)+.19*pow(gleam,22.);
	}else if(skin){
		specular=(.154*lacquer+.011*(1.-skin_tone))*pow(gleam,52.);
	}else if(!eye){
		specular=(textile==2?.132:textile==1?.048:.013)*pow(gleam,textile==2?32.:12.);
	}
	if(bolt>0 && part!=4){
		specular=(bolt>=13?.002:.013)*pow(gleam,11.)+(.139*cloth_gloss+.492*thread_gold)*pow(gleam,24.+53.*thread_gold);
		specular+=pile*.101*edge*max(.0,.49+turn);
	}
	float fresnel=bolt>=13?.007:eye?.001:part==4?.197:skin?.012:hair?.068:.028;
	float mix_in=eye?.10:.0;
	DIFFUSE_LIGHT+=flux*tone*mix(blur,.815,mix_in);
	SPECULAR_LIGHT+=flux*(specular+fresnel*edge)*SPECULAR_AMOUNT*mix(vec3(1.),ALBEDO,.265);
}
