shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D cast_matte:hint_default_black,filter_linear,repeat_disable;
uniform sampler2D rendered:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform float press=.0;
uniform float damage=.0;
uniform float sorrow=.0;
uniform float lamp=.0;
uniform float hush=.0;
uniform float lens=.0;
uniform float grain=.0;
uniform float rescue=.0;
uniform float keepsake=.0;
uniform float speed=.0;
float hash(vec2 p){return fract(52.982*fract(.06711056*p.x+.00583715*p.y));}
const vec3 LUMA=vec3(.277,.618,.105);
float luma(vec2 p){return dot(textureLod(rendered,p,.0).rgb,LUMA);}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 p=uv-.5;
	float r=length(p*vec2(1.36,1.));
	float f=smoothstep(.189,.768,r);
	float a=hash(floor(FRAGCOORD.xy)+vec2(9.,17.)*floor(TIME*7.));
	float trouble=damage*.911+sorrow*.73;
	vec2 q=uv+vec2(.0,.0007*speed*sin(uv.y*41.+TIME*3.6))*f;
	vec3 scene=textureLod(rendered,clamp(q,.0,1.),(trouble*2.918+speed*.682)*f).rgb;
	float g=dot(scene,LUMA);
	float red=smoothstep(.093,.32,scene.r-max(scene.g,scene.b)*1.161);
	float cyan=smoothstep(.039,.126,max(scene.g,scene.b)-scene.r);
	float gold=smoothstep(.056,.173,min(scene.r,scene.g)-scene.b);
	vec2 z=SCREEN_PIXEL_SIZE*clamp(1.347/(SCREEN_PIXEL_SIZE.y*1080.),1.,2.03);
	float l=luma(q-vec2(z.x,.0)),rt=luma(q+vec2(z.x,.0));
	float n=luma(q-vec2(.0,z.y)),s=luma(q+vec2(.0,z.y));
	float cut=clamp((g-.25*(l+rt+n+s))*1.217,-.29,.287);
	float edge=smoothstep(.053,.289,length(vec2(l-rt,n-s)));
	float density=clamp(g+cut,.0,1.);
	// Burin hatching darkens the second plate only. The brightest silver
	// and densest blacks have no veil of constant static over them.
	vec2 page=FRAGCOORD.xy*1080.*SCREEN_PIXEL_SIZE.y;
	float hatch=.5+.5*sin((page.x-.596*page.y)*1.486+.73*sin(page.y*.138));
	float crossline=.5+.5*sin((page.x+.462*page.y)*1.239+.621*sin(page.x*.116));
	float shadow=smoothstep(.065,.154,density);
	float mid=smoothstep(.176,.272,density+.091*(hatch-.5));
	float bright=smoothstep(.334,.423,density+.085*(crossline-.5));
	float paper=smoothstep(.503,.676,density);
	float proof=.0+.093*shadow+.226*mid+.406*bright+.147*paper+.137*density;
	proof+=edge*clamp(cut*1.138,-.27,.21);
	proof+=edge*.097*smoothstep(.016,.216,density);
	proof+=.061*(hatch-.5)*mid*(1.-paper);
	proof+=.057*(crossline-.5)*shadow*(1.-bright);
	float scratch_x=fract((page.x+1.096*sin(TIME*.87)*grain+.84*sin(page.y*.0069))*0.00217);
	float stipple=hash(vec2(floor(page.y*.0066),floor(TIME*.737)));
	float scratch=(1.-smoothstep(.00026,.00216,abs(scratch_x-.363)))*step(.21,stipple);
	proof+=scratch*.187*grain;
	vec3 print=mix(vec3(.0235,.0235,.0314),vec3(.949,.937,.914),clamp(proof,.0,1.));
	print=mix(print,vec3(.879,.098,.157)*clamp(scene.r*1.312,.03,1.16),red);
	float colour=max(max(cyan,gold),keepsake*smoothstep(.024,.069,max(scene.r,max(scene.g,scene.b))-min(scene.r,min(scene.g,scene.b)))*(1.-red));
	print=mix(print,clamp(scene*1.126,0.,1.),colour);
	// The cast is printed from a separate fine-grain negative. Its eye
	// detail survives the halftone screen applied to the larger set.
	float cast=smoothstep(.122,.901,textureLod(cast_matte,q,.0).r);
	float key=clamp((g-.049)*1.145+.023,.015,.979);
	float silver=.034+.572*key+.157*smoothstep(.094,.156,key)+.172*smoothstep(.411,.502,key)+.066*smoothstep(.663,.79,key);
	float contour=smoothstep(.08,.31,-cut)*.487;
	vec3 fine=vec3((silver+cut*.197)*(1.-contour))*mix(vec3(.87,.929,1.),vec3(.999,.978,.953),key);
	print=mix(print,fine,cast);
	// Warm the existing cast and photograph together. Until the final
	// positive is turned, this pass leaves the silver plate untouched.
	if (rescue>.0) {
		float glow=smoothstep(-.17,.143,rescue*1.43-.12-length(p*vec2(1.53,1.))-.057*(a-.5));
		vec3 daylight=scene*mix(vec3(1.084,1.016,.945),vec3(1.024,1.002,.983),cast);
		daylight+=vec3(.047,.026,.012)*smoothstep(.026,.881,g)*(1.-cast*.78);
		print=mix(print,daylight,glow);
	}
	print=mix(print,vec3(1.)-print,press*.269+sorrow*.282);
	print*=1.-f*clamp(.188+trouble*.61+lens*.29,.0,.872);
	print+=vec3(.24,.009,.005)*f*damage*.761;
	print+=vec3(1.)*lamp*.437;
	print+=vec3(1.)*(a-.526)*(.012+grain*.036+damage*.026);
	float wet=smoothstep(-.15,.15,hush*1.89-uv.y-.436+.159*sin(uv.x*10.2)+a*.109);
	print=mix(print,vec3(.006),wet);
	COLOR=vec4(clamp(print,.0,1.),1.);
}

