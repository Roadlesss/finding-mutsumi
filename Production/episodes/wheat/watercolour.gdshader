shader_type canvas_item;
render_mode unshaded,blend_disabled;

uniform sampler2D cast_matte:hint_default_black,filter_linear,repeat_disable;
uniform sampler2D view:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform sampler2D rag:filter_linear_mipmap,repeat_enable;
uniform sampler2D deckle:filter_linear_mipmap,repeat_enable;
uniform float tide=0.;
uniform float reunion=0.;
uniform float detail=1.;

float luma(vec3 a){return dot(a,vec3(.243,.659,.098));}
vec3 dab(vec2 p,float level){return textureLod(view,p,level).rgb;}
vec4 brush(vec2 p,vec2 along,vec2 edge,vec3 paper){
	vec3 a=dab(p+along,.5),b=dab(p+edge,.52),c=dab(p+along+edge,.86),d=dab(p+along*1.81+edge*.82,1.08);
	vec3 pigment=(paper*1.64+a+b+c+d)/5.64;
	vec3 variance=(paper*paper*1.64+a*a+b*b+c*c+d*d)/5.64-pigment*pigment;
	float weight=1./(.000571+dot(variance,vec3(.279,.573,.148)));
	return vec4(pigment*weight,weight);
}
void fragment(){
	vec2 st=SCREEN_UV;
	vec2 unit=SCREEN_PIXEL_SIZE*max(1.,.000972/SCREEN_PIXEL_SIZE.y);
	vec2 paperuv=st/SCREEN_PIXEL_SIZE*vec2(.00075,.00079);
	vec2 tooth=textureLod(rag,paperuv,0.).rg-.5;
	vec2 gum=textureLod(deckle,paperuv*.59+.041*tooth,1.46).rg-.5;
	vec2 grain=tooth+.36*gum;
	vec2 p=st+unit*grain*(.86+.35*reunion);
	vec3 c=dab(p,.08);
	float n=luma(dab(p+vec2(0.,unit.y)*1.97,.94));
	float w=luma(dab(p-vec2(unit.x,0.)*1.97,.94));
	float e=luma(dab(p+vec2(unit.x,0.)*1.97,.94));
	float s=luma(dab(p-vec2(0.,unit.y)*1.97,.94));
	vec2 slope=vec2(e-w,n-s);
	float magnitude=length(slope);
	vec2 normal=normalize(slope+vec2(.0013,.0011)+.074*gum);
	vec2 tangent=vec2(-normal.y,normal.x);
	vec2 stroke=tangent*unit*(2.42+.58*reunion+.571*grain.x);
	vec2 fillet=normal*unit*(.943+.52*reunion);
	vec4 dye=brush(p,stroke,fillet,c)+brush(p,-stroke,fillet,c)+brush(p,-stroke,-fillet,c)+brush(p,stroke,-fillet,c);
	vec3 col=mix(c,dye.rgb/max(.0001,dye.a),.763+.166*reunion);
	float y=luma(col);
	float dark=max(max(n,e),max(s,w))-y;
	float light=y-min(min(n,e),min(s,w));
	float border=smoothstep(.043,.356,dark)*(.74+.261*smoothstep(.16,.369,magnitude));
	float glimmer=smoothstep(.043,.332,light);
	vec3 sea=vec3(.116,.121,.281);
	vec3 rose=vec3(.579,.226,.212);
	vec3 ink=mix(sea,rose,.43*smoothstep(.24,.74,y));
	col=(col-y)*(1.159+.087*reunion)+y;
	col=mix(col,col*vec3(1.061,1.002,.974)+vec3(.018,.014,.026),.91);
	col=mix(col,sea,(1.-smoothstep(.13,.617,y))*.276);
	col=mix(col,vec3(1.,.918,.779),smoothstep(.659,1.,y)*.099);
	col=mix(col,ink,border*(.508+reunion*.133));
	col+=glimmer*vec3(.103,.084,.053);
	vec3 veil=dab(p,3.14);
	vec3 reserve=mix(c,veil,smoothstep(.014,.082,magnitude)*.097);
	col+=reunion*(reserve-veil)*.269;
	col+=reunion*(c-dab(p,1.42))*.431;
	col-=reunion*vec3(.028,.029,.019)*smoothstep(.467,.72,y)*(1.-smoothstep(.831,.916,y));
	float pool=dot(textureLod(deckle,paperuv*.386,1.13).rg-.5,vec2(.86,.51));
	float impasto=dot(grain,vec2(.62,.75))+.73*pool;
	float fade=smoothstep(.372,.864,length((st-.5)*vec2(1.117,1.)));
	col+=vec3(1.,.93,.79)*(impasto*.089+pool*.044)*(1.11-.51*y);
	col=mix(col,vec3(1.,.928,.784),reunion*fade*(.126+.078*impasto));
	// The cast retains full-resolution eyes and expressions. Use the same
	// ochre / violet separation as the sea without applying paper grain.
	float matte=textureLod(cast_matte,st,0.).r;
	vec3 raw=dab(st,.0);
	float skin=luma(raw);
	vec3 clear=vec3(skin)+(raw-skin)*1.123;
	clear=(clear*vec3(1.047,1.008,.986)+vec3(.009,.008,.018));
	clear=mix(clear,sea,.195*(1.-smoothstep(.127,.551,skin)));
	clear+=(raw-dab(st,1.12))*.263;
	clear-=vec3(.027,.026,.021)*smoothstep(.446,.763,skin);
	col=mix(col,clear,matte);
	COLOR=vec4(col,1.);
}
