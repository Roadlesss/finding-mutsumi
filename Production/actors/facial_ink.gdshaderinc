// Expressive paint attached to the original fitted head. All masks live in
// the original artist's atlas. No neutral-position vertex can be moved here.
uniform vec4 lashes=vec4(0.);     // left closure, right closure, half-lid, joy
uniform vec4 lids=vec4(0.);       // startled, concentration, gaze x,y
uniform vec4 eyebrows=vec4(0.);   // left, right, worried, knitted
uniform vec4 speech=vec4(0.);     // jaw, smile, pout, rounded vowel
uniform vec3 nuance=vec3(0.);     // spread, cheek heat, catchlight

float edge_ink(float d,float aa){
	return 1.-smoothstep(-aa,aa,d);
}
vec3 expressions(vec2 st,bool bright){
	vec2 p=st*1254.;
	vec2 base=p;
	float ex=abs(p.x-627.);
	float side=sign(p.x-627.);
	float cy=bright?292.:888.;
	float v=p.y-cy;
	vec2 axis=vec2(bright?224.:216.,cy);
	float q=ex-axis.x;
	float aa=clamp(.46*(fwidth(p.x)+fwidth(p.y)),.74,5.2);
	float fact=bright?1.:.74;
	vec3 cream=texture(cotton,vec2(.507,bright?.139:.608),-.5).rgb;
	vec3 dark=bright?vec3(.073,.023,.051):vec3(.145,.083,.076);
	float blink=p.x>=627.?lashes.x:lashes.y;
	float e=clamp(blink+.37*lashes.z+.21*lashes.w+.117*lids.y,0.,1.);
	float raise=p.x>=627.?eyebrows.x:eyebrows.y;
	float smile=clamp(speech.y,0.,1.);
	float wide=lids.x;
	float yb=(bright?-138.:-114.);
	float brow=1.-smoothstep(yb-2.,yb+16.,v);
	float slope=clamp((q-8.)/120.,-1.,1.);
	float inner=brow*(1.-smoothstep(116.,225.,abs(q)));
	float arch=26.*raise-20.*eyebrows.z*slope+eyebrows.w*(34.*slope-12.);
	p.y+=arch*inner;
	p.x+=side*13.*eyebrows.w*inner;
	vec2 gaze=vec2(lids.z*23.,-lids.w*19.);
	float socket=1.-smoothstep(.68,1.,length(vec2(q/(bright?122.:117.),(v-4.)/(bright?76.:55.))));
	p-=gaze*socket;
	p.y-=(v-23.)*wide*.17*step(yb,v)*(1.-smoothstep(115.,168.,abs(q)))*(1.-smoothstep(53.,88.,v));
	vec3 original=texture(cotton,p/1254.,-.53).rgb;
	vec3 ret=original;
	// Calm the outer lash using an occluding upper lid. The pupil remains round.
	float ocular=(1.-smoothstep(177.,205.,abs(q)))*smoothstep(yb-1.,yb+15.,v)*(1.-smoothstep(92.,110.,v));
	if(e>.0001 && ocular>.0){
		float a=clamp((q-(bright?11.:17.))/(bright?127.:128.),-1.3,1.32);
		float top=(bright?-74.:-47.)+(bright?66.:19.)*a*a-5.*a;
		float edge=(bright?42.:34.)-a*a*21.-a*4.;
		float happy=-12.+a*a*34.;
		edge=mix(edge,happy,lashes.w);
		float arrive=mix(top,edge,e)-lids.y*20.*a*(1.-blink);
		float minx=(bright?-108.:-105.);
		float maxx=(bright?154.:149.);
		float shape=smoothstep(minx,minx+50.,q)*(1.-smoothstep(maxx-29.,maxx,q));
		float closed=smoothstep(.56,.965,e);
		float lid=edge_ink(v-arrive,aa);
		float skin=max(lid,closed);
		// The lash at full closure has both tips tapered. Fold and lower lash vanish
		// with the volume of visible sclera, never by vertically compressing the iris.
		vec3 ink=mix(original,cream,skin);
		float stroke=(bright?12.3:9.2)*(1.-.44*e)*shape;
		float lash=edge_ink(abs(v-arrive)-stroke,aa)*smoothstep(.0,.16,shape);
		float wing=(1.-smoothstep(118.,161.,q))*smoothstep(80.,116.,q);
		float taper=edge_ink(abs(v-arrive+(q-98.)*.21)-4.3*wing,aa)*wing;
		float crease=edge_ink(abs(v-arrive+24.-6.*e)-1.,aa)*shape*(1.-closed);
		ink=mix(ink,dark,.25*crease);
		ink=mix(ink,dark,max(lash,taper));
		ret=mix(ret,ink,smoothstep(0.,.13,e)*ocular);
	}
	float cusp=base.x-627.;
	float lip=base.y-(bright?533.:1127.);
	float a_open=clamp(speech.x,0.,1.);
	float oo=clamp(speech.w,0.,1.);
	float pout=speech.z;
	float reply=clamp(max(max(a_open*11.,pout*4.),max(smile*3.4,nuance.x*3.2)),0.,1.);
	if(abs(lip)<77. && abs(cusp)<142. && reply>0.){
		float width=mix(bright?72.:36.,85.,smile)+nuance.x*21.+a_open*(bright?17.:32.);
		width=mix(width,39.+a_open*3.,oo*.84);
		float u=cusp/max(21.,width);
		float end=clamp(1.-u*u,0.,1.);
		
		float center=(bright?-14.:1.3)*u*u+2.2;
		center+=(-14.*smile+19.*pout)*u*u+smile*u*2.;
		
		float upper=center-(.84+10.*a_open+7.*oo*a_open)*pow(end,.6);
		float lower=center+(1.6+48.*a_open+7.*oo*a_open)*pow(end,.76);
		float spread=1.-smoothstep(width-1.5,width+1.5,abs(cusp));
		float sd=max(upper-lip,lip-lower);
		float mouth=(edge_ink(sd-1.,aa))*spread;
		float gloss=edge_ink(abs(lip-lower-7.)-1.,aa)*end*end;
		vec3 flesh=mix(cream,vec3(1.,.59,.5),.096*exp(-.00135*lip*lip)*end);
		vec3 cavity=mix(vec3(.164,.042,.059),vec3(.586,.128,.166),smoothstep(0.,49.,lip-upper));
		float tip=lower-lip;
		float archlip=18.*a_open*clamp(1.-(u-.06)*(u-.06)*1.4,0.,1.);
		float tongue=edge_ink(tip-archlip,aa)*smoothstep(.12,.35,a_open);
		float teeth=edge_ink(lip-upper-10.4*a_open*end,aa)*smoothstep(.07,.27,a_open)*(1.-oo);
		cavity=mix(cavity,vec3(.965,.312,.346),tongue);
		cavity=mix(cavity,vec3(.986,.924,.859),teeth);
		vec3 outline=vec3(.252,.072,.095);
		cavity=mix(outline,cavity,edge_ink(sd+1.98,aa)*smoothstep(.018,.1,a_open));
		vec3 paint=mix(flesh,cavity,mouth)+.053*gloss;
		float local=(1.-smoothstep(117.,134.,abs(cusp)))*(1.-smoothstep(62.,75.,abs(lip)));
		ret=mix(ret,paint,reply*local);
	}
	float blush=length(vec2((ex-282.)/97.,(v-130.)/58.));
	ret=mix(ret,vec3(1.,.274,.29),nuance.y*.25*(1.-smoothstep(.09,1.,blush)));
	return ret;
}
