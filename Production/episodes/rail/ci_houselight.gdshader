shader_type canvas_item;
render_mode unshaded;
// Ray spread and bloom on the negative, after the printing dots. End points
// are the live lantern positions and floor contacts from the stage camera.
uniform vec4 marks[3]; // xy floor, z cross section, w lamp dimmer
uniform vec4 lights[3]; // xy incident bar, z colour, w travel
uniform int count=1;
uniform float shade=.0;
uniform float burn=.0;
uniform float clock=.0;
uniform float wide=1.77778;
uniform float ease=1.;
uniform float frame=.0;
float grain(vec2 p){
	vec3 q=fract(p.xyx*vec3(.102,.117,.093));
	q+=dot(q,q.yzx+27.17);return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 p=vec2(UV.x*wide,UV.y);
	vec2 d=vec2(UV.x-.5,UV.y-.397);
	float wing=smoothstep(.26,.59,length(d*vec2(1.,.96)));
	vec3 amber=vec3(.99,.616,.181);
	vec3 honey=vec3(1.,.915,.663);
	vec3 fresnel=vec3(.0);
	vec3 dust=vec3(.0);
	float house=0.;
	float haze=.0;
	float ink=.0;
	for(int i=0;i<3;i++){
		if(i>=count){break;}
		vec4 target=marks[i];
		vec4 bar=lights[i];
		vec2 foot=target.xy;
		float launch=bar.y;
		float w=max(target.z,.002);
		float intensity=target.w;
		float t=(p.y-launch)/max(.001,foot.y-launch);
		float u=clamp(t,.0,1.);
		float x=mix(bar.x,foot.x,u);
		float r=w*(.14+.86*u);
		float alpha=abs(p.x-x)/max(r,.001);
		float dark=length((p-foot+vec2(.0,w*.95))/vec2(w*1.11,w*1.48));
		float lift=1.-smoothstep(.62,1.351,dark);
		float footlight=length((p-foot)/vec2(w,w*.214));
		float circle=1.-smoothstep(.577,1.09,footlight);
		float gilded=(.47+.53*cos(alpha*25.-.62*clock+bar.w))*sin(alpha*16.+.89*clock+bar.w);
		float cone=(1.-smoothstep(.7,1.07,alpha))*(1.-smoothstep(.671,1.026,t))*smoothstep(.0,.17,t);
		float fade=cone*(.127+.058*gilded+.083*pow(max(.0,1.-alpha),4.));
		fade+=.068*(1.-smoothstep(.006,.069,abs(alpha-.82)))*(1.-smoothstep(.376,.826,t));
		float fall=clamp(fade*(.993-.681*lift)+.139*circle,.0,.46)*intensity;
		vec3 colour=mix(honey,amber,.424);
		if(bar.z>.53)colour=mix(vec3(.493,.568,1.),vec3(.848,.971,1.),.453);
		else if(bar.z<-.53)colour=vec3(1.,.337,.111);
		house=max(house,max(circle,lift));
		haze+=fall;
		ink+=cone*intensity;
		fresnel+=colour*fall;
	}
	vec2 cell=(p+vec2(0.,clock*.032))*53.;
	vec2 k=floor(cell);
	float seed=grain(k);
	vec2 shift=fract(cell)-(.5+.314*vec2(sin(seed*31.+clock*1.172),cos(seed*71.72+clock)));
	float glitter=step(.877,seed)*(1.-smoothstep(.0,.061+.07*seed,length(shift)))*(.5+.5*cos(seed*31.4+clock*4.31))*clamp(ink,.0,1.);
	float outer=shade*(.136+.553*(1.-clamp(house,.0,1.))+.139*wing);
	float vignette=clamp(outer*(1.-burn*.776),.0,.814);
	float mist=clamp(haze+.538*glitter*ease,.0,.794);
	float a=vignette+mist*(1.-vignette);
	vec3 cab=vec3(.03,.007,.039)*(1.-frame*.774);
	vec3 c=(max(vec3(.0),fresnel)+glitter*ease*honey*.538)+cab*vignette*(1.-mist);
	COLOR=vec4(c/max(.001,a),a);
}
