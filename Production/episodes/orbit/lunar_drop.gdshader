shader_type spatial;
render_mode unshaded, cull_disabled;
// Stage cloth painted to look like a lunar hemisphere. The gilded selvedge,
// stitched gores and the unlit reverse become visible when the flats swing.
uniform sampler2D frost : source_color, repeat_enable, filter_linear_mipmap;
uniform float lamps : hint_range(0.0,1.0) = 1.0;
uniform vec3 key_dir = vec3(-0.66,0.44,0.51);

float dice(vec2 q){
	vec3 a=fract(vec3(q.xyx)*vec3(.1377,.1269,.1621));
	a+=dot(a,a.yzx+16.18);
	return fract((a.x+a.y)*a.z);
}
float vein(vec2 q){
	vec2 c=floor(q), v=fract(q);
	v=v*v*(3.-2.*v);
	return mix(mix(dice(c),dice(c+vec2(1.,0.)),v.x),mix(dice(c+vec2(0.,1.)),dice(c+1.),v.x),v.y);
}
float impact(vec2 q) {
	vec2 b=floor(q);
	float h=.0;
	for(int i=-1;i<=1;++i) {
		for(int j=-1;j<=1;++j) {
			vec2 a=b+vec2(float(i),float(j));
			float r=dice(a-7.);
			vec2 o=a+.24+.52*vec2(dice(a),dice(a+31.));
			vec2 f=(q-o)/(.064+.223*r);
			float d=length(f);
			float rim=1.-smoothstep(.0,.25,abs(d-1.));
			h+=r*(rim*(.47-.47*f.x)-.45*(1.-smoothstep(.62,1.,d)));
		}
	}
	return h;
}
void fragment(){
	vec2 uv=UV*2.-1.;
	float r=length(uv);
	float z=sqrt(max(.0001,1.-r*r));
	vec3 N=normalize(vec3(uv.x,-uv.y,z));
	float sun=dot(N,normalize(key_dir));
	vec2 sphere=vec2(atan(N.x,N.z),asin(N.y));
	float mare=.62*vein(sphere*4.)+.29*vein(sphere*10.)+.09*vein(sphere*27.);
	float p=impact(sphere*4.6)+.5*impact(sphere*18.);
	float grain=texture(frost,UV*4.).r;
	float powder=(.43+.69*smoothstep(.28,.66,mare)+p*.26)*(.88+.36*grain);
	vec3 moon=mix(vec3(.012,.025,.049),vec3(1.34,1.55,1.78),smoothstep(-.024,.77,sun));
	moon=moon*powder+vec3(.21,.48,.86)*pow(1.-z,3.)*(.29+smoothstep(-.44,1.,sun));
	float seam=1.-smoothstep(.002,.006,abs(fract(UV.x*14.)-.5));
	vec3 canvas=vec3(.024,.019,.018)*(.44+grain*1.8);
	float hem=smoothstep(.987,.995,r);
	vec3 surface=mix(canvas,moon,lamps)*(1.-seam*.45*(1.-lamps*.93));
	ALBEDO=mix(surface,vec3(.25,.145,.054),hem*(1.-lamps));
}
