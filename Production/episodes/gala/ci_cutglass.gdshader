shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D glass_back : hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D sheet_tone : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_rough : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 local;

void vertex(){
	local=VERTEX;
}

void fragment(){
	// Each crystal's existing polished facets refract the ceiling, not an
	// opaque beige bead. Cold moonlight competes with its brass setting.
	vec2 q=vec2(local.x+.47*local.z,local.y);
	vec2 stress=texture(sheet_normal,q).xy*2.-1.;
	float fine=texture(sheet_rough,q).r;
	vec3 crystal=texture(sheet_tone,q).rgb;
	vec3 basis=normalize(NORMAL+vec3(stress*.011,.0));
	float fres=pow(clamp(1.-dot(VIEW,basis),.0,1.),3.);
	vec3 bounce=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,basis);
	vec2 skew=refract(-VIEW,basis,.676).xy;
	vec2 disp=skew*(.089/max(1.7,length(VERTEX)));
	vec2 p=SCREEN_UV+disp;
	float rr=textureLod(glass_back,p+disp*.078,.0).r;
	float gg=textureLod(glass_back,p,.0).g;
	float bb=textureLod(glass_back,p-disp*.081,.0).b;
	vec3 lamp=vec3(1.,.609,.229);
	vec3 glass=vec3(.569,.78,.962);
	float window=pow(clamp(1.-abs(bounce.y-.08),.0,1.),4.);
	float filament=pow(clamp(1.-abs(bounce.y-.51),.0,1.),16.);
	float key=pow(clamp(dot(bounce,normalize(vec3(.581,.917,.411))),.0,1.),22.);
	key+=pow(clamp(dot(bounce,normalize(vec3(-.719,.89,-.36))),.0,1.),39.);
	vec3 foil=mix(glass,lamp,clamp(.416+.54*bounce.y,.0,1.));
	vec3 transmitted=vec3(rr,gg,bb)*vec3(.984,.961,.923);
	ALBEDO=foil*.16+crystal*.077;
	METALLIC=.322;
	NORMAL=basis;
	ROUGHNESS=.057+fine*.061;
	SPECULAR=.777;
	CLEARCOAT=.884;
	CLEARCOAT_ROUGHNESS=.079;
	EMISSION=transmitted*.494+foil*(.093+fres*.47)+lamp*(.603*filament)+glass*window*.123+vec3(1.,.894,.743)*key*1.713;
}
