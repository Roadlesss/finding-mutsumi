shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D stock_base:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stock_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stock_rough:hint_default_white,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stock_ao:hint_default_white,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 wash:source_color;
uniform vec4 patina;
uniform bool coated=false;
uniform float salt=0.0;
uniform float mid=.16;
uniform float pitch=.57;
varying vec3 local_p;
varying vec3 local_n;

void vertex(){
	// Use physical metres also on scaled instances of the same column/handrail.
	vec3 axes=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local_p=VERTEX*axes/pitch;
	local_n=NORMAL;
}

void fragment(){
	vec3 axis=abs(local_n);
	vec2 plane=axis.x>axis.y && axis.x>axis.z?local_p.zy:(axis.y>axis.z?local_p.xz:local_p.xy);
	vec2 a=plane+vec2(salt,.27+salt*.41);
	vec2 b=mat2(vec2(.806,.592),vec2(-.592,.806))*a*.274+vec2(.13,.73);
	vec3 stain=texture(stock_base,a).rgb;
	vec3 broad=texture(stock_base,b).rgb;
	float tone=dot(mix(stain,broad,.258),vec3(.2126,.7152,.0722));
	float fleck=clamp((tone-mid)/(mid+.012),-1.,1.08);
	float polish=texture(stock_rough,a).r;
	float oxide=texture(stock_rough,b).r;
	float cavity=texture(stock_ao,a).r;
	vec2 normal_xy=texture(stock_normal,a).xy*2.-1.;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec2 da=dFdx(a),db=dFdy(a);
	vec3 tan1=dx*db.y-dy*da.y;
	vec3 tan2=dy*da.x-dx*db.x;
	float rev=sign(da.x*db.y-da.y*db.x);
	tan1*=rev*inversesqrt(max(dot(tan1,tan1),1.e-14));
	tan2*=rev*inversesqrt(max(dot(tan2,tan2),1.e-14));
	float bend=smoothstep(.022,.25,length(fwidth(NORMAL)));
	float trim=bend*smoothstep(.28,.74,1.-polish+.18*fleck);
	float steel=patina.y;
	float pit=clamp((1.-cavity)*1.23+max(0.,-fleck)*.32+length(normal_xy)*.112,0.,1.);
	vec3 n=normalize(NORMAL+(tan1*normal_xy.x+tan2*normal_xy.y)*patina.z);
	NORMAL=n;
	vec3 pigment=wash.rgb*(1.+fleck*patina.w);
	vec3 bare=mix(pigment*1.27,vec3(.49,.456,.39),.34*steel);
	ALBEDO=mix(pigment,bare,trim*(.12+.41*steel))*(1.-pit*.17);
	ROUGHNESS=clamp(patina.x+(polish-.49)*.33+(oxide-.5)*.16+pit*.133-trim*.141,.151,.957);
	METALLIC=clamp(steel+.11*trim*steel-.055*pit,.0,.89);
	SPECULAR=.34+.23*steel;
	AO=clamp(1.-pit*.57,.38,1.);
	AO_LIGHT_AFFECT=.25;
	CLEARCOAT=coated?.162:0.;
	CLEARCOAT_ROUGHNESS=clamp(.34+.27*oxide,.32,.66);
}
