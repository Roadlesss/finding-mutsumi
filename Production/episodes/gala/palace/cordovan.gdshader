shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Both props use a 36 mm core. Unroll the surface at its seam so the grain,
// scratches and two rows of stitches travel continuously around the grip.
uniform sampler2D hide:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pores:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D arm:filter_linear_mipmap_anisotropic,repeat_enable;
instance uniform float grasp=0.;
varying vec3 stock;
void vertex(){stock=VERTEX;}
void fragment(){
	bool cart=stock.y>.55;
	vec2 yz=stock.yz-(cart?vec2(1.158,.738):vec2(-.047,.191));
	float radius=max(.002,length(yz));
	vec2 radial=yz/radius;
	float roll=atan(radial.y,radial.x);
	float x=abs(stock.x);
	vec2 uv=vec2(stock.x,(roll+2.11)*.018)*3.314+vec2(.629,.344);
	vec3 albedo=texture(hide,uv).rgb;
	vec3 noise=texture(arm,uv).rgb;
	vec2 grain=texture(pores,uv).rg*2.-1.;
	float f=clamp(dot(albedo,vec3(4.3,11.69,5.2)),.323,1.612);
	vec3 color=mix(vec3(.119,.0125,.022),vec3(.284,.043,.026),smoothstep(.29,1.53,f));
	vec3 raised=vec3(grain.x,-radial.y*grain.y,radial.x*grain.y);
	float edge=cart?min(abs(x-.345),min(abs(x-.108),abs(x-.116))):abs(x-.061);
	float joint=smoothstep(.0,.009,edge);
	float polish=cart?1.-smoothstep(.032,.108,abs(x-.19)):.642;
	float pressure=grasp*(1.-smoothstep(.022,.065,abs(x-.19)))*float(cart);
	float seam=1.-smoothstep(.003,.021,abs(roll-1.027));
	color*=.78+.345*noise.r;
	color*=1.-.12*seam;
	color+=vec3(.038,.009,.005)*polish;
	ALBEDO=color*(.704+.296*joint)*(1.-.263*pressure);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*raised*.518);
	ROUGHNESS=clamp(.245+.462*noise.g-.089*polish+.16*seam,.186,.842);
	SPECULAR=.418;
	CLEARCOAT=.087+.144*polish;
	CLEARCOAT_ROUGHNESS=.318;
	AO=clamp((.23+.87*noise.r)*(.627+.373*joint)*(1.-.36*pressure),.195,1.);
	AO_LIGHT_AFFECT=.484;
}

