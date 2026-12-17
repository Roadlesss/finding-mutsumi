shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D cast_matte:hint_default_black,filter_linear,repeat_disable;
uniform sampler2D screen_image:hint_screen_texture,filter_linear,repeat_disable;
uniform vec4 state;
uniform vec4 effects;
uniform vec2 engraving=vec2(.0);
uniform vec4 tragedy=vec4(0.);
uniform vec4 memory=vec4(0.);
uniform float stamp;

const vec3 INK=vec3(.03137,.02745,.03529);
const vec3 STONE=vec3(.56078,.52157,.45490);
const vec3 SLATE=vec3(.14118,.18824,.21961);
const vec3 DRY_LAKE=vec3(.32941,.07451,.09412);
const vec3 AMBER=vec3(.72157,.46275,.17255);
const vec3 MOON=vec3(.77255,.828,.828);
const vec3 SHADE=vec3(.1176,.110,.143);
const vec3 LUMA=vec3(.299,.584,.117);
float grain(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1093,.1039,.0973));
	q+=dot(q,q.yzx+23.34);
	return fract((q.x+q.y)*q.z);
}
float value(vec2 uv){
	vec2 cell=floor(uv);
	vec2 mix0=fract(uv);
	mix0=mix0*mix0*(3.-2.*mix0);
	return mix(mix(grain(cell),grain(cell+vec2(1.,.0)),mix0.x),mix(grain(cell+vec2(.0,1.)),grain(cell+vec2(1.)),mix0.x),mix0.y);
}
// Single full-resolution exposure. Rich garnet and amber separate in
// the lights; cool violet ink fills the toe of the continuous curve.
vec3 burnish(vec3 source,float portrait){
	float lum=dot(source,LUMA);
	float warm=smoothstep(.027,.267,source.r-source.b);
	float sun=warm*smoothstep(.04,.243,source.g-source.b);
	float red=warm*(1.-sun);
	float cold=smoothstep(.018,.196,source.b-source.r);
	float deep=1.-smoothstep(.018,.477,lum);
	float gleam=smoothstep(.46,.976,lum);
	vec3 dye=source-vec3(lum);
	vec3 night=vec3(.837,.979,1.147);
	vec3 gold=vec3(1.083,.995,.824);
	vec3 glaze=mix(night,gold,clamp(.19+.74*sun+.83*gleam+.17*red,.0,1.));
	float proof=lum*(.801+.34*smoothstep(.054,.354,lum)+.072*sun-.139*gleam);
	vec3 result=glaze*proof+dye*(.48+.16*cold+.187*sun+.297*red);
	result+=vec3(.014,.014,.025)*deep;
	result+=red*vec3(.046,-.011,.016)*(1.-gleam);
	result=mix(result,source*vec3(1.028,.983,.966),.66*portrait);
	return max(result,vec3(.009,.008,.015));
}
void fragment(){
	vec2 v=SCREEN_UV-.5;
	float side=smoothstep(.18,.69,length(v));
	float spread=side*side;
	float dash=state.x*.83+effects.w*.56;
	vec3 base=textureLod(screen_image,SCREEN_UV,.0).rgb;
	float actor=smoothstep(.122,.891,textureLod(cast_matte,SCREEN_UV,.0).r);
	vec3 glass=burnish(base,actor);
	glass=mix(glass,INK,spread*(.278+.433*state.w));
	glass=mix(glass,DRY_LAKE,side*effects.x*.46);
	glass=mix(glass,MOON,spread*dash*.113);
	glass+=AMBER*.078*spread*state.z;
	glass=mix(glass,vec3(1.,.887,.764),state.y*(.367+.321*side));
	glass=mix(glass,mix(INK,vec3(.913,.937,1.),effects.z),effects.y);
	// Deep ink gathers in the margins of the plate like an uneven wash.
	// During a break the two edges close separately, like ripped proofs.
	float verge=max(abs(v.x),abs(v.y));
	float extent=length(v*vec2(.98,1.04));
	float ink0=0.;
	if(verge>.344){
		float speckle=grain(floor(SCREEN_UV/SCREEN_PIXEL_SIZE));
		float pools=value(v*vec2(15.73,21.7))+.347*value(v*vec2(62.,51.));
		float distance0=extent+(pools-.627)*.061+.012*(speckle-.5);
		float mask0=smoothstep(.372,.524,verge);
		ink0=smoothstep(.389,.727,distance0)*mask0;
		glass=mix(glass,INK*.423,ink0*(.632-.388*effects.x));
		if(engraving.y>.0 && v.y>.291){
			vec2 anchor=vec2(.5-abs(v.x),.5-v.y)/SCREEN_PIXEL_SIZE;
			anchor*=max(1920.*SCREEN_PIXEL_SIZE.x,1080.*SCREEN_PIXEL_SIZE.y);
			float sink=length((anchor-vec2(166.,26.))/vec2(415.,v.x>.0?205.:149.));
			float wash=1.-smoothstep(.216,1.032,sink+.11*(pools-.573)+.016*speckle);
			glass=mix(glass,INK*.448,.636*wash*smoothstep(.344,.395,v.y)*(v.x>.0?1.:engraving.x));
		}
		float pigment=(.43+.091*sin(stamp*5.3))*effects.x;
		glass=mix(glass,DRY_LAKE,ink0*pigment);
		if(tragedy.x>.003){
			float tear=value(vec2(v.x*19.,sign(v.y)*5.));
			float fibres=value(v*vec2(354.,45.))-.5;
			float stains=value(v*vec2(31.,34.))+.216*value(v*134.);
			float press=smoothstep(.012,.783,tragedy.x);
			float channel=abs(v.y)-.511+press*(.088+.035*tear+.018*fibres+.013*(speckle-.31));
			float stamp0=smoothstep(-.005,.003,channel);
			float splash=smoothstep(.72,.768,stains+.191*speckle)*smoothstep(.33,.599,distance0);
			float slit=abs(v.y+.48*v.x-.18);
			float slash=smoothstep(.736,.94,value(vec2(v.x*13.,slit*596.)))*smoothstep(.46,.633,distance0);
			glass=mix(glass,vec3(.008,.004,.011),max(stamp0,max(slash,splash)*press));
		}
	}
	float bruised=tragedy.y*clamp((.64+tragedy.w*v.x)*side+ink0*.634,.0,1.);
	glass=mix(glass,vec3(.624,.066,.041),bruised*.761);
	float ruby=smoothstep(.55,.87,base.r-max(base.g,base.b));
	glass=mix(glass,vec3(1.,.103,.056),ruby*smoothstep(.0,.04,tragedy.z));
	float lock=smoothstep(.0,.27,tragedy.z)*(.156+.165*tragedy.z+.061*sin(stamp*16.));
	glass+=vec3(.891,.027,.015)*(ink0*(lock+memory.w));
	if(memory.x+memory.y>.002){
		float roll=grain(vec2(floor(SCREEN_UV.y*174.),floor(stamp*27.)));
		float dir=atan(v.y,v.x);
		float tooth=value(vec2(dir*31.,memory.y*8.3))*.51+value(vec2(dir*9.,memory.y*17.))*.39;
		float ring=extent+.115*(tooth-.47)*memory.y;
		float fall=smoothstep(.341,.99,memory.x);
		vec3 after=textureLod(screen_image,SCREEN_UV-v*.044*fall+vec2(.009*(roll-.5),.0),.0).rgb;
		float x=dot(mix(glass,after,.171),LUMA);
		glass=mix(glass,vec3(.961,.844,.886)*x+vec3(.031,.005,.031),fall);
		float width=.691-memory.y*.68;
		float rim=smoothstep(width-.138,width+.019,ring);
		glass=mix(glass,vec3(.191,.012,.109),rim*.712*fall);
		glass=mix(glass,vec3(.013,.003,.028),smoothstep(width-.073,width+.039,ring));
	}
	if(memory.z>.0){
		vec3 focus=base;
		glass=mix(glass,focus,.81*memory.z);
		glass=mix(glass,vec3(.94,.889,.82),memory.z*.816);
	}
	COLOR=vec4(glass,1.);
}

