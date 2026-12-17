shader_type canvas_item;
uniform sampler2D cast_matte:hint_default_black,filter_linear,repeat_disable;
uniform sampler2D frame : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float amount;
uniform float flash;
uniform float after_dark;
uniform float danger;
uniform float pulse;
uniform float kick;
uniform float tear;
uniform float still;
uniform float black;
float mottling(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1093,.1039,.0973));
	q+=dot(q,q.yzx+23.34);
	return fract((q.x+q.y)*q.z)-.5;
}
uniform float grab=0.;
uniform float rewind=0.;
uniform float wake=0.;
uniform float clock=0.;
uniform float bleed=0.;
// Specular and refraction are tied to the same moving surface normal.
vec3 liquid(vec2 uv,float secs,float n){
	float tt=secs+11.67*n;
	float bead=floor(tt/17.817);
	float age=mod(tt,17.817);
	float side=(n>.5)?.732:.197;
	float path=side+.145*mottling(vec2(bead+3.,n+.44));
	float y=-.037+pow(age*.182,1.93)+.014*sin(age*7.43);
	float x=path+.006*sin(y*12.41)+.003*sin(age*2.268);
	vec2 centre=(uv-vec2(x,y))*vec2(1.7778,1.);
	vec2 d=centre*vec2(181.,85.+27.*cos(age*.78));
	float m=1.-smoothstep(.42,1.19,dot(d,d));
	float shine=pow(max(.0,dot(normalize(vec3(d,.389)),vec3(-.383,-.472,.792))),12.);
	float w=.54+.46*cos(7.*age);
	float trail=abs(uv.x-path-.006*sin(uv.y*12.41)-.003*sin(age*2.268));
	float rill=(1.-smoothstep(.00015,.0016,trail))*smoothstep(.0,.408,y-uv.y)*(1.-smoothstep(.0,.265,y-uv.y))*(.48+.52*w);
	float strength=mix(.13,.24,w)*m;
	return vec3(d*.041*strength+vec2((uv.x-path)*rill*.096,rill*.0041),strength*(.498*shine+.049)-.016*m*d.y+.015*rill);
}
const vec3 LUMA=vec3(.269,.632,.099);
float tone(vec3 rgb){return dot(rgb,LUMA);}
vec3 sakura_cel(vec2 uv,vec3 raw,vec3 gauze,float seed){
	// A registered dark line on the shadow side, and a hairline on the
	// opposite edge. Sample in pixels, so the pen does not double at 4K.
	vec2 px=vec2(1.)/vec2(textureSize(frame,0));
	float nib=clamp(.00113/px.y,.91,2.1);
	vec2 x=vec2(nib*px.x,.0);
	vec2 y=vec2(.0,nib*px.y);
	float t=tone(raw);
	vec3 n=textureLod(frame,uv-y,.38).rgb;
	vec3 e=textureLod(frame,uv+x,.38).rgb;
	vec3 w=textureLod(frame,uv-x,.38).rgb;
	vec3 s=textureLod(frame,uv+y,.38).rgb;
	vec3 dx=e-w;
	vec3 dy=n-s;
	vec3 nw=textureLod(frame,uv-x-y,.28).rgb;
	vec3 ne=textureLod(frame,uv+x-y,.28).rgb;
	vec3 sw=textureLod(frame,uv-x+y,.28).rgb;
	vec3 se=textureLod(frame,uv+x+y,.28).rgb;
	dx=(ne+se-nw-sw+2.*dx)*.25;
	dy=(ne+nw-se-sw+2.*dy)*.25;
	float gradient=sqrt((dot(dx,dx)+dot(dy,dy))*.306);
	float center=tone((n+e+s+w)*.25);
	float tooth=(center-t)*2.71;
	float pen=smoothstep(.121,.367,gradient+.54*max(.0,tooth));
	pen*=.24+.76*smoothstep(-.082,.066,tooth);
	float fine=smoothstep(.157,.378,tooth);
	float wet=max(fine,pen);
	vec3 ink=mix(vec3(.069,.179,.219),vec3(.219,.127,.109),smoothstep(-.012,.121,raw.r-raw.b));
	vec3 spread=mix(raw,(n+e+s+w)*.25,.211);
	spread=mix(spread,gauze,.153*(1.-smoothstep(.034,.158,gradient)));
	float paper=tone(spread);
	vec3 pigment=(spread-vec3(paper))*1.279;
	float exposure=.37*paper+.04+.082*smoothstep(.158,.199,paper)+.133*smoothstep(.387,.418,paper)+.143*smoothstep(.619,.648,paper)+.153*smoothstep(.813,.837,paper);
	// Two key colours span the same actual sun shadow. Keep petals coral
	// and lay a cooler violet over the bell tower and the shaded reveals.
	float light=smoothstep(.604,.641,paper);
	float shade=smoothstep(.263,.306,paper);
	vec3 base=vec3(exposure)+pigment;
	base*=mix(vec3(.907,.942,1.082),vec3(1.047,1.005,.982),light);
	base+=vec3(.03,.027,.064)*(1.-light)*shade;
	base+=vec3(.02,.011,.025)*smoothstep(.714,.921,paper);
	base=mix(base,vec3(1.,.979,.971),smoothstep(.93,1.,paper)*.37);
	base=mix(base,min(ink,base*.536+.046),wet*.849);
	return base+.005*seed;
}
void fragment(){
	vec2 v=SCREEN_UV-.5;
	float rd=dot(v,v);
	float shadow=smoothstep(.078,.449,rd);
	float iris=after_dark*danger*(.81+.19*pulse);
	float edge=smoothstep(.047-.034*iris,.381-.227*iris,rd);
	float blur=smoothstep(.097-.054*iris,.417-.185*iris,rd)*iris;
	float matte=smoothstep(.436,.444,max(abs(v.x),abs(v.y)));
	vec2 uv=SCREEN_UV-v*rd*.009*after_dark;
	float band=floor((uv.y+.061*TIME)*34.);
	float rolled=mottling(vec2(band,floor(TIME*11.)));
	float displaced=pow(abs(rolled)*1.91,4.);
	float rip=1.-smoothstep(.016,.163,abs(uv.y-(1.026-tear)*1.097));
	uv.x+=tear*(rolled*.07*displaced+sin(uv.y*115.)*.004+rip*.071);
	uv.y+=tear*(.017*displaced);
	uv-=.0064*v*kick;
	uv+=vec2(.00041,-.00097)*kick;
	float water=0.;
	if(after_dark>.999){
		uv-=v*rd*(danger*.038+grab*.032)*(1.-still);
		if(bleed>.01){
			vec3 drop=(liquid(uv,clock-4.33,0.)+liquid(uv,clock-4.33,1.))*bleed;
			uv+=drop.xy;
			water=drop.z;
		}
		if(rewind>.0){
			float slew=sin(floor(TIME*23.)*.72);
			float reverse=mottling(vec2(floor(uv.y*48.),floor(TIME*15.)));
			uv.x+=rewind*(.073*reverse*reverse*reverse+.094*rip*reverse+.012*slew);
			uv.y=fract(uv.y+rewind*rewind*(.117*slew+.016*reverse));
		}
	}
	uv=clamp(uv,vec2(.0),vec2(1.));
	vec2 fringe=v*edge*(.00042+.00172*after_dark+.0054*iris+.014*rewind+.005*grab);
	float level=blur*(3.49+.72*pulse)+wake*(1.11+rd*4.71);
	vec3 c=textureLod(frame,uv,level).rgb;
	c=vec3(textureLod(frame,uv+fringe,level).r,c.g,textureLod(frame,uv-fringe,level).b);
	float l=dot(c,vec3(.29,.58,.13));
	float tick=floor(TIME*18.)*(1.-still);
	float fleck=mottling(floor(FRAGCOORD.xy*.85)+tick*.731);
	vec3 sun=vec3(.0);
	if(after_dark<.999){
		sun=sakura_cel(uv,c,textureLod(frame,uv,2.26).rgb,fleck);
		sun*=1.-.074*shadow;
	}
	vec3 cold=mix(vec3(l),c,.874);
	cold*=vec3(.79,.991,1.063);
	float value=smoothstep(.027,.639,l);
	cold*=.72+.431*value;
	cold+=vec3(.003,.009,.018)*(1.-value);
	float tape=.76+.24*sin((FRAGCOORD.y+.619)*2.97);
	cold*=.953+.056*tape;
	cold+=vec3(.009,.032,.028)*rip*tear;
	cold*=1.-edge*(.339+danger*(.341+.178*pulse));
	cold+=vec3(.013,.092,.065)*tear*rip;
	float analogue=mottling(vec2(floor(FRAGCOORD.y),tick))*.68+fleck*.77;
	float static_line=pow(max(.0,.37+analogue),4.);
	cold+=fleck*mix(.018,.044,1.-l)+vec3(.766,1.,.85)*water;
	cold+=static_line*vec3(.63,.874,.926)*danger*danger*.177*(1.-still*.812);
	cold=mix(cold,cold*vec3(.903,1.073,1.)+vec3(.001,.004,.002),.71*(1.-value));
	cold+=vec3(.075,.008,.017)*shadow*danger*(.737+.53*pulse);
	cold*=1.-black;
	vec3 stock=mix(sun,cold,after_dark);
	float figure=smoothstep(.157,.897,textureLod(cast_matte,uv,.0).r);
	if(figure>.0){
		vec3 raw=textureLod(frame,uv,.0).rgb;
		float y=tone(raw);
		float key=smoothstep(.35,.399,y);
		float shine=smoothstep(.664,.695,y);
		vec3 cel=mix(raw,vec3(y),-.071)*mix(vec3(.864,.909,1.054),vec3(1.033,1.006,.994),key);
		cel+=vec3(.039,.026,.021)*shine;
		float contour=smoothstep(.069,.241,length(vec2(dFdx(y),dFdy(y))));
		cel=mix(cel,vec3(.093,.119,.163),.311*contour);
		vec3 portrait=mix(raw*vec3(.81,.987,.963),vec3(.122,.231,.212),.082*(1.-key));
		portrait*=1.-edge*danger*.216;
		stock=mix(stock,mix(cel,portrait*(1.-black),after_dark),figure);
	}
	if(rewind>.0){
		float old=textureLod(frame,uv+vec2(.021*rolled,-.016),2.3).g;
		float grain=tone(stock)*.751+old*.201+.022+.067*analogue+.113*static_line;
		vec2 slip=vec2(.008*rewind*(.62+abs(rolled)),.0);
		float r=tone(textureLod(frame,uv+slip,.9).rgb);
		float b=tone(textureLod(frame,uv-slip,.9).rgb);
		vec3 print_color=vec3(r*.73+grain*.18,grain*.984,b*.83+grain*.39);
		print_color=max(vec3(.0),(print_color-.124)*1.847+.087);
		stock=mix(stock,print_color,rewind);
	}
	stock=mix(stock,vec3(.016,.034,.038),matte*amount*.913);
	if(grab>.0){
		float field=mottling(vec2(floor(uv.y*193.),floor(clock*24.)));
		float lurch=smoothstep(.482,.992,grab)*smoothstep(.12,.55,rd);
		stock+=vec3(.074,.032,.031)*(field+.24*fleck)*grab*(1.-still);
		stock=mix(stock,stock*vec3(.452,.056,.068)+vec3(.12,.0,.012),lurch);
	}
	stock*=1.-black;
	float frame_line=1.-smoothstep(.0001,.0013,abs(max(abs(v.x),abs(v.y))-.441));
	stock+=mix(vec3(.823,.625,.557),vec3(.267,.456,.411),after_dark)*amount*frame_line;
	COLOR=vec4(mix(stock,vec3(.937,.964,.931),flash*.551),1.);
}
