shader_type canvas_item;
render_mode unshaded;
uniform int reel=1;
uniform vec2 extent=vec2(445.,110.);
uniform float reveal=0.;
uniform float gloss=0.;
uniform float stress=0.;
uniform float dusk=0.;
uniform vec4 accent:source_color;
uniform vec4 stock:source_color;

float hair(float d,float t){
	return 1.-smoothstep(t,t+.84,abs(d));
}
float grain(vec2 p){
	vec3 p3=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
void fragment(){
	vec2 uv=UV;
	vec2 p=uv*extent;
	float ry=min(p.y,extent.y-p.y);
	float rx=min(p.x,extent.x-p.x);
	float x=p.x,y=p.y;
	float d=min(rx,ry);
	float t=UV.x+UV.y*.068;
	float e=0.;
	float deco=0.;
	float mask=1.;
	vec3 bg=stock.rgb;
	vec3 ink=accent.rgb;
	float fog=.0;
	float alpha=.89;
	float seed=grain(floor(p*.91));
	float brush=sin(uv.x*12.7)*.35+sin(uv.x*37.3)*.4;
	if(reel==1){
		// Rounded emulsion gate with a sprocket strip at one end.
		d=min(d,rx+ry-6.);
		e=max(hair(d-2.,.35)*.43,hair(x-19.,.5)*.89);
		float hole=min(3.-abs(x-10.),2.-abs(mod(y+2.,11.)-5.5));
		mask*=1.-smoothstep(-.6,.5,hole)*step(7.,ry);
		deco+=step(ry,3.)*step(x,16.)*.84;
		deco+=step(x,16.)*.14;
		bg*=1.03+seed*.095;
	}else if(reel==2 && dusk<.5){
		// Soft deckle edge, folded ribbon.
		d=min(d,p.x+abs(p.y-extent.y*.5)*.4-5.);
		d-=seed*.95+brush;
		e=hair(ry-5.-brush,.18)*.32;
		deco=smoothstep(.40,.78,uv.x)*.08+step(x,8.+brush)*.91;
		bg+=vec3(.028,.035,.031)*(seed-.52);
	}else if(reel==2){
		float jump=floor(TIME*14.);
		float glitch=grain(vec2(floor(y/4.),jump));
		d-=smoothstep(.947,1.,glitch)*stress*12.;
		e=hair(x-3.,.7)*.6+step(ry,2.)*step(x,11.);
		bg+=vec3(.017,.039,.031)*grain(floor(p)+jump)*.51;
		alpha=.70+sin(y*2.)*.023;
	}else if(reel==3){
		d=min(d,rx+ry-11.);
		d=min(d,length(vec2(x-38.,ry))-3.8);
		e=hair(d-4.,.32)*.88+step(ry,2.)*.27;
		deco=step(abs(x-38.),.52)*step(mod(y,6.),3.);
		deco+=step(rx,12.)*.15;
	}else if(reel==4){
		d=min(d,rx+ry-5.)-seed*.91;
		e=hair(d-4.,.4)*step(mod(x+y,6.),4.)*.37;
		deco=(1.-smoothstep(6.,13.,x))*.52;
		bg*=.94+seed*.11+brush*.019;
	}else if(reel==5){
		d=min(d,min(rx+ry-11.,length(vec2(rx,ry))-10.));
		e=hair(d-2.,.4)*.94+hair(d-5.,.24)*.51;
		deco=hair(ry-6.-abs(sin(x*.175))*3.,.32)*.33;
	}else if(reel==6){
		d=min(d,min(x+extent.y-y-18.,extent.x-x+y-18.));
		e=hair(d-1.5,.53)+.83*step(rx,23.)*step(ry,5.);
		deco=step(mod(y*1.5,4.),.65)*.071+step(x,7.)*.45;
		// A short luminous scan behind the pin keeps even blackened steel legible.
		float v=length((p-vec2(63.,53.))/vec2(39.,62.));
		float backlight=1.-smoothstep(.02,1.24,v);
		alpha=.84+.13*backlight;
		bg+=vec3(.086,.224,.251)*backlight;
	}else if(reel==7){
		d-=max(0.,4.05*brush)*step(x,8.)+seed*1.1;
		e=step(extent.y-y,2.)+step(x,3.);
		deco=step(ry,5.+4.*step(mod(x,26.),1.3))*step(mod(x,5.2),1.1)*.81;
		bg+=vec3(.11,.036,.031)*(seed-.44);
	}else{
		d=min(d,rx+ry-2.5);
		e=.91*hair(p.y-extent.y+2.,.57);
		fog=pow(1.-uv.x,3.)*.26;
		alpha=.84-.15*uv.x;
	}
	vec3 col=mix(bg,ink,clamp(deco+e+fog,0.,1.));
	float stripe=1.-smoothstep(.008,.105,abs(t-gloss));
	col+=ink*stripe*(.065+max(deco,e)*.75)*(1.-dusk);
	float edge=1.-smoothstep(reveal*1.10-.07,reveal*1.10,1.-uv.x);
	COLOR=vec4(col,mask*alpha*smoothstep(-.5,.98,d)*edge)*COLOR;
}
