shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, fog_disabled;
uniform sampler2D coast:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform sampler2D rose:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform int motif=1;
uniform float seed=1.;
uniform float flight=1.;
float y(vec3 a){return dot(a,vec3(.22,.68,.1));}
void fragment(){
	vec2 uv=UV-.5;
	float r=length(uv);
	float theta=atan(uv.y,uv.x)+seed;
	vec3 normal=normalize(NORMAL);
	vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	float turn=pow(1.-abs(dot(VIEW,normal)),2.);
	vec2 bend=vec2(face.x,-face.y)*.048+vec2(normal.x,-normal.y)*.036;
	vec2 pos=SCREEN_UV+bend+.051*uv;
	vec2 spread=(.00194+.0041*turn)*normalize(vec2(.4,1.)+uv);
	vec3 field=vec3(textureLod(coast,pos+spread,.34).r,textureLod(coast,pos,.29).g,textureLod(coast,pos-spread,.39).b);
	float light=y(field);
	float ridge=1.-smoothstep(.0,.042,COLOR.r);
	float deck=1.-smoothstep(.013,.026,COLOR.r);
	vec3 ink=vec3(.031,.026,.075);
	vec3 shine=vec3(1.42,.846,.273);
	vec3 shade=field;
	float fog=.692+.124*turn;
	if(motif==1){
		float cut=abs(uv.x);
		if(cut>.385&&cut<.475&&abs(fract(UV.y*9.)-.5)<.278)discard;
		vec3 negative=mix(vec3(.028,.004,.006),vec3(.751,.014,.018),pow(max(.0,1.-light),.69));
		shade=.637*mix(negative,ink,max(step(.374,cut),step(.963,fract(UV.y*2.+.1))));
	} else if(motif==7){
		float frame=step(.321,abs(uv.x))+.5*step(.46,abs(uv.y));
		vec3 wash=vec3(.039,.026,.073)+vec3(.751,.719,.661)*pow(max(0.,1.-light),1.43);
		shade=mix(wash,vec3(.641,.012,.009),min(1.,frame));
		if(abs(uv.x)>.367 && abs(fract(UV.y*8.)-.5)<.214)discard;
	} else if(motif==2){
		vec2 dotp=mat2(vec2(.815,.579),vec2(-.579,.815))*uv*vec2(20.,32.);
		float dots=smoothstep(.021,.116,length(fract(dotp)-.5)-.41+.47*light);
		shade=mix(vec3(.286,.022,.136),vec3(1.012,.551,.702),dots);
		shade=mix(shade,vec3(1.,.884,.726),.761*step(.614,light));
	} else if(motif==3){
		float trim=fract(uv.y*4.+cos(theta)*.29);
		vec3 paper=mix(vec3(.101,.284,.286),vec3(.999,.712,.268),step(.17,trim));
		paper*=.76+.24*step(.11,uv.x-uv.y*.3);
		shade=mix(paper,field,.218);
	} else if(motif==4){
		vec2 p=floor(pos*vec2(137.,78.))/vec2(137.,78.);
		float bands=floor(y(textureLod(coast,p,1.).rgb)*5.+.43)*.2;
		shade=mix(vec3(.031,.163,.249),vec3(.29,.871,.214),bands);
		shade=mix(shade,vec3(1.18,.942,.34),step(.74,bands));
		shade+=.065*step(.72,fract(UV.y*15.));
	} else if(motif==5){
		vec4 stained=texture(rose,uv*1.237+.5);
		shade=stained.rgb*(1.57+.62*light);
		fog=.869*stained.a;
		if(stained.a<.18)discard;
	} else {
		vec2 dots=fract(UV*21.+cos(24.*UV.y)*.922)-.5;
		float lane=1.-smoothstep(.004,.032,abs(uv.x+.127*sin(uv.y*4.+seed)));
		float stars=step(length(dots),.073)*step(.214,cos(UV.y*6.));
		shade=mix(vec3(.014,.022,.103),vec3(.068,.476,.823),light*.716+lane*.862+stars);
	}
	vec3 spec=mix(shine,vec3(1.418,1.473,1.278),step(.6,fract(seed)));
	vec3 glint=vec3(.89,1.131,1.241);
	float ribbon=sin(seed+.34*TIME);
	float sweep=1.-smoothstep(.012,.049,abs(uv.x-.32*uv.y-.361*ribbon));
	float lens=1.-smoothstep(.0,.146,COLOR.r);
	float glitter=pow(max(.0,dot(face,normalize(vec3(.243,.617,.79)))),11.);
	float strength=ridge*.734+.118*lens;
	float opacity=.149+.126*clamp(light,.0,1.)+.15*turn;
	if(motif==5){opacity=.121;strength*=.81;}
	shade=mix(shade,field,opacity);
	shade+=glint*(.119*glitter+.259*sweep+.121*turn)+spec*lens*.161;
	ALBEDO=mix(shade,spec,strength);
	EMISSION=spec*(ridge*.439+.047*lens+sweep*.072)*flight;
	ALPHA=clamp(flight*(fog+.268*deck+.174*sweep),0.,.968);
}
