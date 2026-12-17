shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled;
// Evaluated per backbuffer pixel. Each city, cloud and star domain moves at
// its own physical rate. The foreground streets are separate 3D meshes.
uniform int scene=0;
uniform sampler2D stratus:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float ink=0.;
vec2 stretch(float x,float y){
	return vec2(abs(mod(x,2.)-1.),clamp(y,.001,.99));
}
uniform bool flying=false;
uniform float seconds=0.;
uniform float parity=1.;
float hash(float n){return fract(sin(n*19.398)*21827.19);}
float field(vec2 v){
	vec3 h=fract(vec3(v.xyx)*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float mist(vec2 st){
	vec2 i=floor(st);
	vec2 f=fract(st);f=f*f*(3.-2.*f);
	return mix(mix(field(i),field(i+vec2(1,0)),f.x),mix(field(i+vec2(0,1)),field(i+vec2(1)),f.x),f.y);
}
float clouds(vec2 q){
	mat2 m=mat2(vec2(1.572,1.431),vec2(-1.431,1.572));
	float n=.0;
	float a=.53;
	for(int i=0;i<5;i++){
		n+=a*mist(q);
		q=m*q+vec2(7.34,48.842);
		a*=.479;
	}
	return n;
}
vec3 city(vec2 p,float scale,float sky,float t,vec3 base){
	vec2 at=vec2((p.x+t)*scale,p.y);
	float id=floor(at.x);
	float y=sky+hash(id+8.2)*5.83+hash(id+.9)*2.85;
	float x=abs(fract(at.x)-.5);
	float spire=hash(id-19.21);
	float shaft=step(x,.382);
	float top=y+(.448-clamp(x,.0,.448))*(spire*3.122+.451);
	top+=step(x,.103)*spire*.439+step(x,.018)*spire*1.169;
	float fl=step(x,.466)*step(at.y,top);
	vec2 uv=vec2(at.x*12.,at.y*7.25);
	float light=step(.846,field(floor(uv)));
	float colour=hash(id*1.36);
	vec3 tone=mix(vec3(.062,.049,.102),vec3(.041,.091,.168),colour);
	vec3 amber=mix(vec3(.17,.49,.79),vec3(1.31,.719,.293),hash(id-.97));
	float sparkle=exp(-length((fract(uv)-.5)*vec2(1.,1.6))*6.71);
	tone+=light*amber*.544*sparkle*shaft*step(at.y,y);
	tone+=amber*exp(-abs(at.y-y+.12)*28.)*step(.713,hash(id+6.))*.299;
	tone+=vec3(.811,.233,.152)*exp(-abs(at.y-top)*14.)*step(x,.02);
	return mix(base,tone,fl*.65);
}
float maria(vec2 v){
	float vulcan=clouds(v*3.4+vec2(.6,4.2))*.62+clouds(v*11.)*.26+.12*mist(v*71.);
	return smoothstep(.308,.661,vulcan);
}
void fragment(){
	vec2 p=(UV-.5)*vec2(110.,55.);
	p.y=-p.y+3.;
	p.x*=parity;
	float t=seconds;
	vec3 night=scene==1?vec3(.027,.009,.092):vec3(.002,.004,.033);
	vec3 haze=scene==0?vec3(.102,.097,.232):(scene==1?vec3(.55,.061,.113):vec3(.034,.086,.187));
	vec3 c=mix(night,haze,exp(-abs(p.y+.43)*.272));
	vec2 q=p+vec2(.18*t,0.);
	float dust=clouds(q*vec2(.089,.281));
	float belt=exp(-abs(p.y-sin(q.x*.088)*4.-5.)*.38);
	c+=mix(vec3(.08,.11,.329),vec3(.198,.095,.19),float(scene==1))*dust*dust*belt*2.51;
	float ribbon=smoothstep(.44,.871,dust);
	c+=vec3(.123,.078,.092)*ribbon*(.1+.9*exp(-abs(p.y)*.168));
	// Both layers use the view ray, so the original painting follows the
	// same horizon across the carriage windows and all four flying walls.
	vec3 look=normalize(mat3(INV_VIEW_MATRIX)*(-VIEW));
	float lon=atan(look.x,-look.z)/6.2831853;
	float latitude=.847-.965*look.y;
	vec2 art=stretch(lon*2.+.832+.00097*t,latitude);
	vec2 brush=stretch(lon*4.+.079-.00279*t,.677-.789*look.y);
	float bank=smoothstep(-.124,.018,look.y)*(1.-smoothstep(.682,.874,look.y));
	float veil=smoothstep(-.12,.046,look.y)*(1.-smoothstep(.433,.759,look.y));
	vec3 dawn=texture(stratus,art).rgb;
	vec3 alto=texture(stratus,brush).rgb;
	vec3 warmth=scene==1?vec3(.86,.399,.55):vec3(.557,.626,1.036);
	c+=ink*(dawn*warmth*.615*bank+max(vec3(0.),alto-vec3(.062,.053,.161))*vec3(.465,.421,.64)*.814*veil);
	for(int i=1;i<4;i++){
		float f=float(i);
		vec2 s=p*f*vec2(.873,.727)+vec2(.0234*f*t,0.);
		vec2 id=floor(s);
		float n=field(id);
		vec2 a=vec2(.17)+vec2(field(id+21.4),field(id+7.21))*.66;
		vec2 r=fract(s)-a;
		float size=.027+.083*f*.25;
		float spike=exp(-abs(r.x)*136.-abs(r.y)*12.)+exp(-abs(r.y)*144.-abs(r.x)*8.72);
		float pulse=.73+.26*sin(17.*n+t*1.72);
		float flare=step(.989,n)*spike*.48;
		c+=step(.861,n)*mix(vec3(.44,.73,1.),vec3(1.,.83,.61),field(id+8.27))*(exp(-length(r)/size*1.75)*1.6+flare)*pulse;
	}
	vec2 moon=p-vec2((scene==1?-5.33:-1.75)+1.18*sin(t*.037),scene==2?4.91:6.117);
	if(flying){
		// One directional sky across side and end walls. The same ray reaches
		// exactly one lunar disk, even when a corner bisects the camera frustum.
		vec3 ray=normalize(mat3(INV_VIEW_MATRIX)*(-VIEW));
		moon=vec2(atan(ray.x,-ray.z)*31.+4.12,ray.y*31.-4.31);
	}
	float radius=scene==2?5.71:3.29;
	float d=length(moon);
	vec2 m=moon/radius;
	c+=vec3(.51,.293,.116)*exp(-abs(d-radius)*.51);
	if(d<radius+.06){
		vec2 round_uv=m*(.695+.306*dot(m,m));
		float albedo=maria(round_uv);
		float edge=1.-smoothstep(.736,1.,d/radius);
		vec3 light=mix(vec3(.639,.399,.218),vec3(1.64,1.341,.894),albedo*.779+.21*edge);
		light*=.91+.09*clamp(length(m+vec2(.733,-.18)),0.,1.);
		c=mix(c,light,1.-smoothstep(radius-.029,radius+.029,d));
	}
	vec2 vapor=p*vec2(.081,.76)+vec2(t*.059+7.2,38.72);
	float w=smoothstep(.505,.812,clouds(vapor))*exp(-abs(p.y-3.57)*.17);
	c=mix(c,vec3(.14,.096,.214)+.33*vec3(.94,.43,.247)*exp(-abs(d-radius)*.26),w*.751);
	if(scene==2)c=city(vec2(p.x,-p.y),.51,-14.5,-t*.54,c);
	c=city(p,.521,scene==0?-5.3:-8.82,t*.384,c);
	c=city(p,.377,scene==0?-6.8:-11.576,t*.917,c);
	for(int k=0;k<3;k++){
		float f=float(k);
		vec2 point=p+vec2(t*(3.7+f*3.8),.0);
		float r=hash(floor(point.x/(5.+f*2.))+25.*f);
		float x=mod(point.x,5.+f*2.)-2.-r*2.;
		float y=p.y-(-3.7+r*4.8+f*.31);
		float spot=length(vec2(x/(1.+f),y));
		vec3 emit=mix(vec3(.7,.156,.14),vec3(1.31,.671,.23),r);
		c+=emit*exp(-spot*6.)*.87;
		c+=emit*exp(-abs(y)*31.-abs(x)*.81)*.65;
	}
	ALBEDO=c;
}
