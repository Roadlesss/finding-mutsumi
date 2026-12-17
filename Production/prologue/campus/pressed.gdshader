shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;

uniform sampler2D base_map:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D groove:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D polish:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cavities:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 pigment:source_color;
uniform int finish=0;
uniform vec3 half_span;
uniform vec3 pivot;
varying vec3 body;
varying vec3 orient;
varying vec3 local;
float thread(vec2 co){
	vec3 u=fract(co.xyx*vec3(.13129,.104153,.110831));
	u+=dot(u,u.yzx+31.71);
	return fract((u.x+u.y)*u.z);
}
void vertex(){
	body=VERTEX;
	orient=abs(NORMAL);
	local=VERTEX-pivot;
}
void fragment(){
	bool page=finish==3;
	bool ivory=finish==5;
	bool brass=finish==1;
	bool enamel=finish==0;
	bool lacquer=finish==2;
	bool leather=finish==4;
	vec3 n=orient;
	vec2 uv=(n.z>max(n.x,n.y)?body.xy:(n.x>n.y?body.zy:body.xz));
	float span=enamel?.258:brass?.231:page?.175:lacquer?.816:.392;
	uv=uv/span+vec2(.671,.343);
	vec3 h=half_span-abs(local);
	vec2 rim=n.z>max(n.x,n.y)?h.xy:(n.x>n.y?h.zy:h.xz);
	float side=min(rim.x,rim.y);
	float edge=1.-smoothstep(.00025,.00411,side);
	float bevel=smoothstep(.0,.326,length(fwidth(NORMAL)));
	float ox=texture(cavities,uv).r;
	float rough=texture(polish,uv).r;
	float dust=texture(base_map,uv).r;
	float fine=texture(polish,uv*vec2(.481,3.14)).r;
	vec3 scratch=texture(groove,uv).xyz*2.-1.;
	float filament=thread(floor(uv*vec2(19.,1292.)));
	float contrast=(dust-.342)*.18+(fine-.49)*.22;
	float fibre=texture(base_map,uv*vec2(1.117,4.9)).g;
	float abrasion=clamp(.25*edge+.714*bevel+.568*edge*smoothstep(.471,.835,fine+.26*filament),.0,1.);
	float rubbing=smoothstep(.298,.72,rough*.5+fine*.69);
	float chipped=abrasion*(.084+.626*rubbing);
	vec3 coat=pigment.rgb*(1.+contrast);
	vec3 foil=mix(vec3(.286,.193,.133),vec3(.547,.514,.459),fine);
	vec3 bright=brass?vec3(.963,.698,.377):foil;
	if(page||leather||ivory){
		coat*=1.08+fibre*.13-.114*edge;
		coat*=1.-(1.-ox)*.14;
	}else{
		coat=mix(coat*(1.+(enamel?.32:.09)*fibre),bright,chipped*(lacquer?.084:.415));
		coat*=1.+(filament-.493)*(brass?.104:.048);
	}
	float f=page?.71:leather?.51:ivory?.335:brass?.277:enamel?.358:lacquer?.148:.42;
	float amplitude=page?.196:leather?.32:ivory?.042:brass?.102:enamel?.162:lacquer?.041:.157;
	float m=brass?.831:enamel?.391:lacquer?.135:finish==6?.694:.007;
	vec3 dx=dFdx(VERTEX);
	vec3 dy=dFdy(VERTEX);
	vec2 ua=dFdx(uv),ub=dFdy(uv);
	vec3 t=dx*ub.y-dy*ua.y;
	vec3 b=dy*ua.x-dx*ub.x;
	float rev=sign(ua.x*ub.y-ub.x*ua.y);
	t*=inversesqrt(max(1.e-15,dot(t,t)))*rev;
	b*=inversesqrt(max(1.e-15,dot(b,b)))*rev;
	vec3 grain=(t*scratch.x+b*scratch.y)*amplitude;
	if(enamel||brass)grain+=b*(filament-.5)*.047;
	NORMAL=normalize(NORMAL+grain);
	ALBEDO=coat;
	SPECULAR=page?.174:brass?.583:.443;
	METALLIC=min(1.,m+chipped*(enamel?.231:.016));
	ROUGHNESS=clamp(f+amplitude*(rough-.438)+.117*chipped,.105,.954);
	AO=clamp((.47+.53*ox)*(.996-.13*edge-.095*bevel),.57,1.);
	AO_LIGHT_AFFECT=.441;
	CLEARCOAT=lacquer?.721:enamel?.36:brass?.062:.0;
	CLEARCOAT_ROUGHNESS=lacquer?.141:.285;
}
