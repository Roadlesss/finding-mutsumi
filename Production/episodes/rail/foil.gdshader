shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float sweep=0.;
uniform float strength=0.;
uniform vec4 hue:source_color=vec4(1.,.87,.59,1.);
uniform float clock=0.;
void fragment(){
	vec2 p=UV;
	float cut=min(min(p.x+p.y,2.-p.x-p.y),min(p.x+1.-p.y,1.-p.x+p.y));
	float mask=smoothstep(.051,.067,cut);
	float d=abs(p.x+p.y*.51-mix(-.29,1.86,sweep));
	float narrow=exp(-d*d*302.);
	float wide=exp(-d*d*33.);
	float hull=min(min(p.x,1.-p.x),min(p.y,1.-p.y));
	float reflection=pow(max(.0,cos(7.4*atan(p.y-.5,p.x-.5)-clock*7.8)),14.)*.6;
	float gold=exp(-pow((hull-.018)*55.,2.))*(.226+reflection);
	float glint=(.315*narrow+.091*wide+gold)*strength*mask;
	COLOR=vec4(hue.rgb*glint,1.);
}
