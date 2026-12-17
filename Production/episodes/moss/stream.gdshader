shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform sampler2D bumps:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool fall=false;
varying vec3 p;
varying float crest;
varying vec2 slope;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float a=p.z*8.+p.x*4.-TIME*4.;
	float b=p.x*17.+p.z*4.+TIME*2.61;
	crest=sin(a)+sin(b)*.64;
	slope=vec2(4.,8.)*.011*cos(a)+vec2(17.,4.)*.008*cos(b);
	if(fall){
		float f=sin(UV.y*42.+UV.x*12.566-TIME*9.4)+.71*cos(UV.y*21.-TIME*7.31);
		VERTEX+=NORMAL*(.009*f+.006*sin(UV.x*18.85+UV.y*8.2-TIME*4.1));
	}else VERTEX.y+=.012*crest;
}
void fragment(){
	vec2 uv=(fall?UV*vec2(.92,.81):p.xz)*vec2(.74,.56);
	vec2 flow=vec2(.028,fall?.94:-.29)*TIME;
	vec2 wobble=vec2(sin(p.x*6.1+p.z*4.15+TIME),cos(p.z*8.11+sin(p.x*13.41)-TIME))*.041;
	vec3 a=texture(bumps,uv-flow*.71+wobble).rgb-.5;
	vec3 b=texture(bumps,uv*1.91+vec2(.093,-.16)*TIME-wobble).rgb-.5;
	vec2 m=a.xy*.67+b.xy*.35-slope;
	vec3 n=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(m.x,.0,m.y));
	NORMAL=n*(FRONT_FACING?1.:-1.);
	float sky=pow(max(0.,1.-abs(dot(n,VIEW))),3.);
	float bank=smoothstep(.76,.997,abs(UV.x*2.-1.));
	vec2 q=uv*vec2(26.,32.)+slope*2.+vec2(.0,TIME*5.);
	float lens=sin(q.x+sin(q.y*.67+TIME)*1.71)+cos(q.y+sin(q.x*.59-TIME)*1.56);
	float glint=pow(max(.0,dot(n,normalize(vec3(-.17,.81,.55)))),92.);
	vec3 jade=mix(vec3(.009,.09,.129),vec3(.026,.293,.372),clamp(.536+.18*crest+.081*lens,.0,1.));
	float beam=smoothstep(1.42,1.96,lens);
	float reflected=smoothstep(.991,1.,cos(uv.x*3.1+uv.y*8.71+sin(q.x*.3+TIME)*.29+lens*.16));
	jade=mix(jade,vec3(.71,.931,.81),.207*sky+.129*bank+.113*reflected);
	float froth=smoothstep(.88,1.36,.29*lens+.36*crest+bank*.89+.54*length(m));
	float fine=sin(q.y*1.64+sin(q.x*1.82+TIME)+2.9*TIME)+.47*cos(q.x*3.2-q.y+TIME);
	float ribbon=smoothstep(1.21,1.46,fine)*(1.-smoothstep(1.39,1.49,fine));
	float seam=smoothstep(.541,1.,bank)*(.46+.24*cos(q.y*.715+TIME*.29));
	jade*=1.-.36*bank+.074*fine;
	froth=clamp(froth+.127*ribbon+.43*seam,.0,1.);
	if(fall){
		float trail=UV.y*19.-TIME*9.;
		float fluting=UV.x*69.115+.94*sin(trail*.42)+.35*cos(trail*1.051+UV.x*18.85);
		float wash=cos(fluting*1.38+trail*.112)*.68+sin(fluting)*.41+.27*sin(fluting*.75+trail*1.49);
		float eddy=sin(trail*2.7+sin(fluting*.41+trail*.731)*1.67)+cos(fluting*.72-trail*.811);
		froth=clamp(.096+.109*wash+.29*smoothstep(.83,1.42,wash)+.046*lens+.18*smoothstep(1.31,1.89,eddy)+.62*smoothstep(.77,1.,UV.y+.02*eddy),.0,.98);
		jade=mix(vec3(.037,.28,.316),vec3(.13,.417,.437),smoothstep(-.94,.81,wash));
		reflected=.27*smoothstep(.84,.99,cos(fluting*2.29-.94));
	}
	vec2 block=floor(vec2(uv.x*83.,uv.y*121.)+vec2(0.,floor(TIME*11.)))/vec2(83.,121.);
	float t=floor(TIME*12.)/12.;
	float fold=cos(block.x*33.+2.*sin(block.y*19.-t*3.))+sin(block.y*44.+block.x*7.+t*1.9);
	float spray=sin(dot(block,vec2(23.2,64.8))+t*2.2)+.36*sin(dot(block,vec2(51.,61.7))-t*5.17);
	float tip=step(1.391,fold)*step(.19,spray);
	float facets=floor((fold*.141+.537+.204*lens)*4.)*.25;
	jade=mix(jade,vec3(.009,.199,.294)+vec3(.017,.271,.264)*facets,.5);
	froth=max(.98*tip,max(floor(froth*4.2)*.241,step(.889,bank)*.59));
	ALBEDO=mix(jade,vec3(.911,.982,.867),froth);
	EMISSION=vec3(.974,.783,.436)*(glint*1.12+reflected*beam*.36)+jade*(.073+beam*.137);
	ROUGHNESS=.413+.083*bank;
	SPECULAR=.322;
	METALLIC=.117;
}

