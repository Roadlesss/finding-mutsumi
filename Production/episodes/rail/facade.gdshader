shader_type spatial;
render_mode unshaded,cull_disabled;
uniform int finish=0;
varying vec3 vertex_pos;
varying vec3 local_face;
varying vec3 world_face;
varying float seed;
float grain(vec2 p){
	vec3 h=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
void vertex(){
	vertex_pos=VERTEX;
	local_face=NORMAL;
	world_face=MODEL_NORMAL_MATRIX*NORMAL;
	seed=grain(vec2(length(MODEL_MATRIX[0].xyz)*395.442,length(MODEL_MATRIX[1].xyz)*194.71));
}
void fragment(){
	vec3 n=normalize(world_face);
	vec3 face=abs(local_face);
	float y=vertex_pos.y;
	float p=face.z>face.x?vertex_pos.x:vertex_pos.z;
	float distance_m=length(VERTEX);
	float depth=smoothstep(4.8,27.,distance_m);
	float valley=1.-smoothstep(.0,2.75,y);
	vec3 sky=vec3(.096,.153,.338);
	vec3 core=mix(vec3(.011,.019,.056),vec3(.048,.035,.091),seed);
	vec3 beam=vec3(.989,.442,.124);
	float rim=clamp(dot(n,normalize(vec3(-.4,.57,.72))),.0,1.);
	vec3 hue=core*(.656+.692*rim)+.077*sky*(n.y+.91);
	float scale_f=1.+floor(seed*3.)*.237;
	if(finish==0 && face.y<max(face.x,face.z)){
		// Recessed arched windows, lancets, tiny candles and varied blind heights.
		vec2 grid=vec2(p*10.6*scale_f,y*6.833*scale_f)+vec2(seed*26.79,1.135*seed);
		vec2 room=floor(grid);
		float id=grain(room+vec2(seed*243.31));
		float row=grain(vec2(room.y,seed*23.75));
		float bay=grain(vec2(room.x,seed+11.49));
		vec2 at=fract(grid)-.5;
		float wing=abs(at.x);
		float arched=length(vec2(at.x,1.38*max(.0,at.y-.098)));
		float edge=max(arched-.156,-at.y-.222);
		float fuzz=clamp(fwidth(at.y)*.31,.016,.117);
		float sash=1.-smoothstep(-fuzz,fuzz,edge);
		float frame=exp(-abs(edge)*24.);
		float mullion=1.-smoothstep(.0,.034,wing);
		float fluted=smoothstep(.346,.429,wing);
		float cornice=exp(-abs(at.y+.383)*21.);
		float recess=smoothstep(.034,.16,wing);
		float tick=grain(room.yx*4.071+seed);
		float occupied=step(.413+row*.214+bay*.153,id);
		float curtain=smoothstep(.032,.277,tick+.128-at.y);
		float tiny=exp(-length(at+vec2(.0,.09))*8.35);
		float glint=exp(-abs(at.x)*6.3-abs(at.y+.068)*7.8);
		beam=mix(mix(vec3(1.486,.728,.277),vec3(.168,.684,1.18),step(.751,tick)),vec3(.898,.343,.205),bay*.47);
		hue*=1.135-.152*recess+.146*fluted+.174*cornice;
		hue+=vec3(.013,.024,.052)*(frame+fluted*.429);
		hue+=beam*occupied*(.214+.786*row)*((1.-.422*mullion)*sash*curtain*.68+tiny*.72+glint*.438);
		hue+=beam*.431*step(.963,row)*exp(-abs(at.y-.33)*19.);
	}
	if(finish==1)hue=mix(vec3(.012,.022,.054),vec3(.059,.091,.153),rim)+.028*seed;
	if(finish==2)hue=mix(vec3(.034,.058,.108),vec3(.276,.179,.128),rim)*(.426+.612*seed)+.102*sky;
	if(finish==3)hue=mix(vec3(2.16,.516,.241),vec3(1.852,1.13,.507),seed);
	// Atmosphere, independent of carriage fog; a luminous layer covers the valley.
	vec3 haze=mix(vec3(.121,.083,.164),vec3(.079,.134,.267),.693*valley+.28*depth);
	float haze_amount=.077+.157*valley+.398*depth;
	ALBEDO=mix(hue,haze,haze_amount)*(1.-depth*.126);
}

