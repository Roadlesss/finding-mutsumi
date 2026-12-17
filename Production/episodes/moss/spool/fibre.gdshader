shader_type spatial;
stencil_mode write, compare_always, 7;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D embroidery:source_color,filter_linear_mipmap_anisotropic;
uniform vec3 dye:source_color=vec3(1.);
uniform vec4 motion=vec4(0.);
uniform vec3 face=vec3(0.);
uniform float exposure=1.;
varying vec3 cloth;
mat2 twist(float a){
	float c=cos(a),s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}
void vertex(){
	cloth=VERTEX;
	vec3 p=cloth;
	float dome=smoothstep(.063,.12,p.y);
	// Turn a whole embroidered head, including the hair and ears. Left and
	// right hand tufts, the hem and the tips of the shoes settle separately.
	vec3 head=p-vec3(0.,.096,0.);
	head.xz=twist(face.y)*head.xz;
	head.xy=twist(face.z)*head.xy;
	head.yz=twist(face.x)*head.yz;
	p=mix(p,head+vec3(0.,.096,0.),dome);
	float sleeve=smoothstep(.033,.07,abs(p.x))*(1.-smoothstep(.041,.095,p.y))*smoothstep(.002,.032,p.y);
	p.y+=sleeve*mix(motion.z,motion.w,step(0.,p.x));
	p.z+=sleeve*.006*sin(motion.x*1.6+p.x*22.);
	p.y+=smoothstep(.041,.081,p.z)*(1.-dome)*max(.0,.008*sin(motion.x+sign(p.x)*1.571));
	p.z+=motion.y*.0035*(1.-dome);
	VERTEX=p;
}
void fragment(){
	vec3 yarn=texture(embroidery,UV).rgb;
	vec3 n=normalize(NORMAL);
	float light=dot(n,normalize(vec3(-.47,.62,.71)));
	float wrap=.57+.23*smoothstep(-.63,.26,light)+.24*smoothstep(-.12,.76,light);
	float fray=pow(1.-abs(dot(n,VIEW)),3.7);
	float shoe=smoothstep(-.001,.05,cloth.y);
	vec3 cured=yarn*wrap*mix(vec3(1.),dye,.13);
	cured+=fray*mix(vec3(.127,.165,.219),dye,.46)*.66;
	cured+=.116*dye*max(.0,-n.y)*smoothstep(.0,.048,cloth.y);
	ALBEDO=cured*exposure*(.73+.27*shoe);
}
