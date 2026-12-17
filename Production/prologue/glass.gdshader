shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never,shadows_disabled;
uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap,repeat_disable;
uniform float snow=1.;
uniform float seam=0.;
uniform vec2 finger=vec2(.34,.56);
float grain(vec2 p){
	vec3 v=fract(vec3(p.xyx)*vec3(.103,.106,.102));
	v+=dot(v,v.yzx+27.33);return fract((v.x+v.y)*v.z);
}
void fragment(){
	vec2 q=UV-.5;
	float t=floor(TIME*23.);
	float field=grain(floor(UV*vec2(489.,347.))+t*23.);
	float crawl=grain(vec2(floor(UV.y*58.),t));
	float bar=1.-smoothstep(.018,.137,abs(fract(UV.y+TIME*.127)-.5));
	float scan=.5+.5*cos(823.*UV.y);
	float film=smoothstep(.89,.982,2.*max(abs(q.x),abs(q.y)));
	float shine=smoothstep(.14,.151,UV.x+UV.y*.4)*(1.-smoothstep(.344,.355,UV.x+UV.y*.4));
	vec2 v=(UV-finger)*vec2(1.43,1.);
	float len=length(v);
	float wobble=cos(11.2*v.y+3.6*TIME)*.044+sin(29.*v.x-2.75*TIME)*.013;
	float pulse=fract(TIME*.5437);
	float wave=(len-wobble-.25*pulse);
	float proximity=exp(-4.42*len);
	float crest=.61*exp(-pow(18.*abs(wave),2.))*(1.-pulse)*seam+.33*proximity*seam;
	vec2 lens=.009*v*proximity*seam+(.015*crest*sin(17.*v.y+4.*TIME))*normalize(v+.0001);
	lens.y+=.0027*seam*sin(4.11*TIME+33.*v.x)*proximity;
	lens.x+=.00022*bar+(crawl-.5)*(.00018+snow*.075);
	vec2 p=SCREEN_UV+vec2(lens.x,-lens.y);
	vec3 refracted=textureLod(scene,p,.0+smoothstep(.226,.632,len)*.14).rgb;
	refracted.r=textureLod(scene,p+lens*.16,.0).r;
	float scanlight=.926+.043*scan+.095*bar;
	vec3 c=refracted*scanlight*vec3(.758,.869,.957)+vec3(.004,.013,.031)*(.34+.46*field+.36*shine);
	c+=vec3(.34,.75,1.12)*crest*(.31+.49*field)*(.46+.67*bar);
	vec3 grit=vec3(.328,.642,.802)*(.09+field*1.44+crawl*.174);
	ALBEDO=mix(mix(c,grit,snow*.78+.22*snow*snow),vec3(.003,.017,.036),film);
	ALPHA=.997;
}