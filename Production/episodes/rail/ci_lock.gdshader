shader_type canvas_item;
render_mode unshaded;
uniform sampler2D key_pass: filter_linear, repeat_disable;
uniform vec3 selected;
uniform vec3 enemy;
uniform vec2 texel;
uniform float phase=0.0;
uniform float weight=0.0;
uniform float hit=0.0;
uniform float fading=0.0;
uniform vec4 region;
uniform vec3 foot_x;
uniform vec3 foot_y;

float shape(vec2 p){
	return clamp(dot(textureLod(key_pass,p,0.).rgb,selected),0.,1.);
}

void fragment(){
	vec2 p=UV;
	vec3 id=textureLod(key_pass,p,0.).rgb;
	float dark=dot(id,enemy);
	float full=clamp(dot(id,selected),0.,1.);
	vec4 ink=vec4(0.024,0.006,0.043,clamp(dark,0.,1.)*weight*.36);
	if (hit>.001){
		float stripe=fract((p.x*1.2+p.y)*196.);
		float value=smoothstep(.35,.92,hit);
		ink=vec4(mix(vec3(1.,.012,.03),vec3(1.,.957,.826),value),full*hit*(.299+.089*stripe));
	}else if(weight>.0 && p.x>region.x && p.x<region.z && p.y>region.y && p.y<region.w){
		float gold=full;
		float ruby=full;
		float glow=full;
		float inside=full;
		for(int i=0;i<12;i++){
			float a=float(i)*.52359878;
			vec2 ray=vec2(cos(a),sin(a))*texel;
			float s=shape(p+ray*2.24);
			gold=max(gold,s);
			inside=min(inside,s);
			ruby=max(ruby,shape(p+ray*5.42));
			glow=max(glow,shape(p+ray*9.22));
		}
		float streak=pow(clamp(.52+.48*cos((p.y+p.x*.187)*17.6-phase*4.32),.0,1.),5.);
		float halo=clamp(.38+.16*sin(phase*4.),.2,.56);
		float edge=max(gold-full,full-inside);
		float alpha=clamp(max(glow*halo,ruby)* (1.-full)+edge+full*(.012+.061*streak),.0,1.);
		vec3 light=mix(vec3(1.,.651,.077),vec3(1.,1.,.878),streak);
		vec3 tone=mix(vec3(.997,.023,.04),light,edge);
		ink=mix(ink,vec4(tone,alpha*weight),max(step(.001,alpha),full));
		vec3 screen=vec3(p,1.);
		vec2 spot=vec2(dot(screen,foot_x),dot(screen,foot_y));
		float d=length(spot);
		float theta=atan(spot.y,spot.x+.00001);
		float notch=abs(fract(theta*.63662-phase*.853+.5)-.5);
		float arc=step(.073,notch)*(1.-smoothstep(.012,.031,abs(d-.805)));
		float claw=step(.47,d)*step(d,.799)*step(notch,(d-.47)*.223);
		float crown=1.-smoothstep(.008,.019,abs(d-.886));
		float dial=max(claw,max(arc,.76*crown))*(1.-full)*weight;
		ink=mix(ink,vec4(mix(vec3(1.,.249,.036),vec3(1.,.879,.32),max(claw,crown)),1.),dial);
	}
	COLOR=ink;
}
