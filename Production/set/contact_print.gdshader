shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
varying vec2 print_uv;

float strip(float d,float r){
	float a=clamp(fwidth(d)*.5,.00021,.008);
	return 1.-smoothstep(r-a,r+a,abs(d));
}

vec3 contact_frame(vec2 q,float n) {
	vec3 sky=mix(vec3(.094,.31,.39),vec3(.47,.71,.74),q.y);
	vec3 ice=vec3(.83,.8,.57);
	float d=length(q-vec2(.2+.18*n,.36));
	sky=mix(sky,ice,strip(d,.11));
	float slope=.13*sin(q.x*5.+n*.7)+.046*sin(q.x*13.+2.3*n);
	sky=mix(sky,vec3(.075,.22,.27),smoothstep(.53,.55,q.y+slope));
	sky=mix(sky,vec3(.035,.1,.145),smoothstep(.69,.71,q.y-.05*sin(q.x*11.+n*5.)));
	vec2 rail=q-vec2(.09+.09*n,0.);
	float bar=strip(rail.y-.76,.011)+strip(rail.y-.915,.009);
	sky=mix(sky,vec3(.48,.55,.52),clamp(bar,0.,1.));
	if(n<.5){
		float tower=strip(q.x-.7,.042)*step(.19,q.y)*step(q.y,.76);
		tower+=strip(q.y-.2,.03)*strip(q.x-.7,.073);
		sky=mix(sky,vec3(.037,.074,.087),clamp(tower,0.,1.));
	} else {
		float blade=strip((q.y-.32)-abs(q.x-.58)*.52,.016)*strip(q.x-.58,.089);
		sky=mix(sky,vec3(.03,.1,.11),blade);
	}
	return sky;
}

void vertex(){print_uv=VERTEX.xz;}
void fragment(){
	vec2 xy=print_uv+vec2(1.0245,.637);
	vec3 base=vec3(.66,.615,.49);
	vec3 print_ink=vec3(.05,.097,.129);
	vec2 contact=(xy-vec2(.064,.596))/vec2(.36,.478);
	float idx=floor(contact.x);
	vec2 f=fract(contact);
	if(contact.x>.0&&contact.x<5.&&contact.y>0.&&contact.y<1.){
		base=print_ink;
		vec2 q=(f-vec2(.038,.116))/vec2(.924,.77);
		if(q.x>0.&&q.x<1.&&q.y>0.&&q.y<1.)base=contact_frame(q,idx);
		float stamp=strip(fract(f.x*8.)-.5,.24)*(strip(f.y-.056,.019)+strip(f.y-.945,.019));
		base=mix(base,vec3(.6,.57,.47),stamp);
	}
	float ruling=strip(xy.y-1.168,.002)+strip(xy.y-.49,.003);
	base=mix(base,print_ink,clamp(ruling*.61,0.,1.));
	vec2 circle=contact-vec2(.55,.57);
	base=mix(base,vec3(.87,.075,.064),strip(length(circle*vec2(.84,.91))-.445,.009));
	ALBEDO=base*.58;
}
