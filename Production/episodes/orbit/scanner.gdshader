shader_type spatial;
render_mode blend_add,depth_draw_never,cull_disabled,unshaded,shadows_disabled,fog_disabled;

uniform bool ray=false;
uniform bool splinter=false;
uniform bool metal=false;
uniform float charge=0.;
uniform float glint=0.;
uniform float pitch=1.;

void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	vec3 glow=vec3(0.);
	vec3 orange=vec3(1.,.112,.016);
	if(splinter){
		float strand=exp(-abs(p.x)*4.37)*(1.-smoothstep(.581,.999,abs(p.y)));
		glow=vec3(8.2,2.91,.226)*strand;
	} else if(ray){
		// The umbra is narrower than a pixel at long range. Integrate across
		// the pixel so a moving line never fragments into a chain of dots.
		float half_width=max(.007,fwidth(p.x)*.52);
		float hot=clamp((.062-abs(p.x)+half_width)/(2.*half_width),0.,1.);
		float aura=exp(-abs(p.x)*6.28);
		glow=(orange*(hot*2.46+aura*.47)+vec3(.934,.396,.153)*hot*hot)*(.58+charge*.57);
	} else if(metal) {
		float radial=exp(-5.*length(p*vec2(.61,1.46)));
		float pin=exp(-r*19.);
		glow=orange*radial*.87+vec3(1.388,.732,.397)*pin*2.24;
		glow*=.61+charge*.59;
	} else {
		// Hot corona on the ship's optical emitter. A single blue-white
		// diffraction cross is reserved for a reflectable attack.
		float v=abs(p.y);
		float u=abs(p.x);
		float radius=max(r,.0001);
		float spine=exp(-v*221.)*exp(-u*3.209);
		float crown=exp(-u*247.)*exp(-v*5.609);
		float halo=exp(-v*48.-u*3.97)+exp(-u*58.-v*7.689);
		float soft=exp(-radius*9.318);
		float fire=exp(-radius*28.14);
		float core=exp(-radius*59.);
		float pupil=clamp(.222+charge*.832,0.,1.);
		glow=orange*(soft*.721+fire*4.713)*pupil;
		glow+=vec3(4.816,1.593,.421)*core*pupil;
		glow+=vec3(1.,.244,.074)*spine*.453*pupil;
		glow+=glint*(vec3(.36,.689,1.)*(halo*.69+soft*1.237)+vec3(6.079,5.427,4.792)*(spine+crown+fire));
	}
	ALBEDO=glow*pitch;
	ALPHA=ray?1.:(1.-smoothstep(.812,1.,r));
}
