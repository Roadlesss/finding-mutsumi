shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform vec4 glaze:source_color;
uniform float chrome=.7;
uniform float dull=.21;
uniform float glow=.0;
uniform int specimen=1;
uniform float depth=.48;
uniform float pitch=.316;
uniform sampler2D tone:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D metal_scan:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D scratches:filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 local;
varying mat3 frame;
varying vec3 facing;
void vertex() {
	frame=mat3(normalize(MODELVIEW_MATRIX[0].xyz),normalize(MODELVIEW_MATRIX[1].xyz),normalize(MODELVIEW_MATRIX[2].xyz));
	local=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	facing=NORMAL;
}
void fragment() {
	vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	vec3 a=abs(facing);
	bool horizontal=(a.y>a.x && a.y>a.z);
	bool sideways=!horizontal && (a.x>a.z);
	vec2 uv=(horizontal?local.xz:(sideways?local.zy:local.xy))/pitch;
	vec3 u=sideways?frame[2]:frame[0];
	vec3 v=horizontal?frame[2]:frame[1];
	vec2 grad=texture(relief,uv).rg-.5;
	float intensity=dot(texture(tone,uv).rgb,vec3(.318,.558,.124));
	float grain=texture(scratches,uv).r;
	float worn=grain-.477;
	vec3 nx=dFdx(n);
	vec3 ny=dFdy(n);
	vec3 vx=dFdx(VERTEX);
	vec3 vy=dFdy(VERTEX);
	float span=max(.00004,length(vx)+length(vy));
	float curve=(dot(nx,vx)+dot(ny,vy))/span;
	float edge=smoothstep(.006,.139,curve)*smoothstep(.156,.874,grain+.114);
	float cavity=smoothstep(.002,.088,-curve);
	float rough_cut=smoothstep(.386,.891,grain)*clamp(length(grad)*4.,.0,1.);
	AO=clamp(1.-.358*cavity-.217*rough_cut,.39,1.);
	AO_LIGHT_AFFECT=.716;
	n=normalize(n+(u*grad.x+v*grad.y)*depth);

	float f=pow(clamp(1.-dot(VIEW,n),0.,1.),3.25);
	vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float h=abs(r.y);
	// Curved silver reflects the warm light rails, opposite sash and cool vault.
	float width=.038+dull*.09;
	float bulb=1.-smoothstep(.016,.068+width,abs(abs(r.z)-.66));
	float mullion=1.-smoothstep(.02,.095+width,abs(abs(r.z)-.449));
	float window=smoothstep(.137,.666,abs(r.x))*(1.-smoothstep(.493,.618,h));
	float crown=1.-smoothstep(.062,.119+width,abs(r.y-.721));
	float table=1.-smoothstep(.021,.066+width,abs(r.y+.427));
	vec3 lamp=vec3(1.17,.728,.396);
	vec3 sky=vec3(.399,.731,1.192);
	vec3 image=(.011+.071*max(r.y,.0))*sky+window*(sky*(.123+.387*mullion)+lamp*(.045+bulb*.782))+
		crown*.462*lamp+table*.328*lamp+sky*f*.223;
	float p=clamp(1.-dull*1.33,.0,1.);
	float grain0=specimen==2?.225:(specimen==3?.862:(pitch>.46?.493:.986));
	float contrast=specimen==2?3.412:(specimen==3?1.719:.511);
	float fleck=clamp((intensity-grain0)*contrast,-.291,.242);
	ALBEDO=glaze.rgb*(1.+worn*.229+fleck+edge*.153)*(1.-cavity*.127);
	ROUGHNESS=clamp(dull+worn*.229-edge*.044,.084,.933);
	METALLIC=chrome*(specimen==1?(.682+.318*texture(metal_scan,uv).r):1.);
	SPECULAR=.487;
	NORMAL=n;
	CLEARCOAT=.318*p;
	CLEARCOAT_ROUGHNESS=.194;
	EMISSION=glaze.rgb*glow+p*image*mix(vec3(.122),glaze.rgb*1.33,chrome)+f*p*vec3(.036,.041,.052);
}

