shader_type canvas_item;
render_mode unshaded;
uniform int leaf=1;
uniform float progress=1.;
uniform float stress=0.;
uniform float gloss=0.;
uniform vec2 extent=vec2(460.,60.);
varying vec2 xy;
void vertex(){xy=VERTEX/extent;}
void fragment(){
	// Engraving moves separately from type, which never enters this shader.
	float t=progress;
	float aperture=1.-xy.x;
	float foil=xy.x+.08*(xy.y-.5);
	if(leaf==1){aperture=xy.y;foil=xy.y;}
	else if(leaf==2||leaf==4){aperture=1.-xy.x+.060*pow(1.-xy.y,2.);foil=xy.x-.14*xy.y;}
	else if(leaf==3){aperture+=.047*(1.-xy.y);}
	else if(leaf==5){aperture=abs(xy.x-.5)*2.;foil=abs(xy.x-.5)*2.-abs(.5-xy.y)*.08;}
	else if(leaf==6){aperture=abs(.5-xy.y)*1.94;foil=1.-xy.x;}
	else if(leaf==7){aperture=xy.x;foil=xy.x;}
	else if(leaf==8){aperture=1.-xy.x+.04*sin(3.14*xy.y);}
	float wipe=1.-smoothstep(1.24*t-.14,1.24*t+.03,aperture);
	if(leaf==9)wipe=progress;
	float glint=(1.-smoothstep(.012,.115,abs(foil-gloss)))*step(.0,gloss)*step(gloss,1.);
	vec3 hue=leaf==6?vec3(.058,.75,1.):leaf==7?vec3(.96,.071,.055):vec3(.96,.739,.456);
	COLOR.rgb+=hue*glint*(leaf==9?.0:.154);
	if(leaf==9)COLOR.rgb+=vec3(.187,.019,.018)*stress;
	if(leaf==8)COLOR.rgb*=mix(.93,.69,smoothstep(.3,.81,xy.x));
	// Treat illustrations as film perforations, stationery edges, lace or
	// focus scales. Keep actual paper only in the pop-up book and the ticket.
	float y=xy.y;
	float x=xy.x;
	float rim=smoothstep(.75,.972,x);
	float tail=smoothstep(.0,.24,x);
	float end=1.-smoothstep(.915,1.,x);
	float top=1.-smoothstep(.075,.25,y);
	float foot=smoothstep(.8,.945,y);
	float feather=sin(clamp(y,.0,1.)*3.14159265);
	float mask=.0;
	if(leaf==1)mask=(.11*feather+top*.78)*end*tail;
	else if(leaf==2)mask=(.19*feather+.54*foot)*tail*end;
	else if(leaf==3)mask=.89;
	else if(leaf==4)mask=.957;
	else if(leaf==5)mask=tail*(.13*feather+max(.65*foot,.84*rim));
	else if(leaf==6)mask=tail*end*(.155*feather+.83*top);
	else if(leaf==7)mask=tail*end*(.114*feather+.74*top);
	else if(leaf==8)mask=tail*end*(.135*feather+.428*foot);
	else if(leaf==9)mask=tail*end*(.18*feather+.52*foot);
	COLOR.a*=wipe*mask;
}
