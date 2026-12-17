shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D paper:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float unroll=.0;
uniform float wet=.0;
uniform float visible_sheet=1.;
float hash(vec2 p){return fract(52.982*fract(.06711056*p.x+.00583715*p.y));}
void vertex(){
	float crease=sin(UV.x*3.14159);
	VERTEX.z+=.089*(crease-.429)*sin(UV.y*3.162+unroll*3.727)*sin(unroll*3.14159);
	VERTEX.y+=(UV.x-.5)*.138*sin(unroll*6.281);
}
void fragment(){
	vec2 q=(UV-vec2(.041,.054))/vec2(.918,.849);
	float d=min(min(q.x,1.-q.x),min(q.y,1.-q.y));
	float noise=hash(floor(UV*vec2(618.,379.)));
	float tear=UV.y-.114*sin(12.*UV.x+1.226)-.091*noise-.019*sin(UV.y*27.)+wet*1.79;
	vec3 c=texture(paper,clamp(q,.0,1.)).rgb;
	float luma=dot(c,vec3(.276,.569,.155));
	vec3 img=mix(vec3(luma),c,1.21);
	img=mix(vec3(.93,.868,.791),img,smoothstep(.0,.006,d));
	vec3 tone=img*(.94+.08*noise);
	tone+=vec3(.85,.142,.074)*exp(-84.*abs(1.27-tear));
	float rag=.008*sin(UV.y*64.)+.009*hash(floor(UV*vec2(181.,367.)));
	float rift=abs(UV.x-.502+rag+.012*sin(UV.y*23.))-.784*wet;
	tone+=vec3(4.714,4.699,4.656)*(1.-smoothstep(.003,.026,abs(rift)))*smoothstep(.0,.023,wet);
	ALBEDO=tone;
	ALPHA=visible_sheet*(1.-smoothstep(1.241,1.327,tear))*smoothstep(-.005,.003,rift+.41*(1.-smoothstep(.0,.039,wet)));
}
