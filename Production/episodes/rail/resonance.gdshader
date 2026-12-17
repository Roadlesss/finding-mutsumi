shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,fog_disabled;
uniform int optic=0;
uniform float strength=0.;
uniform float time=0.;
uniform float burst=0.;
varying vec3 p;
void vertex(){p=VERTEX;}
// Extended from Godot VFX Library, energy_barrier.gdshader (MIT).
// The two hex lattices live on the projector dome, not a flat full-screen quad.
float hex_dist(vec2 q) {
	q = abs(q);
	float c = dot(q, normalize(vec2(1., 1.732)));
	return max(c,q.x);
}
float tiles(vec2 uv){
	vec2 stride=vec2(1.,1.7320508);
	vec2 a=mod(uv,stride)-.5*stride;
	vec2 b=mod(uv+.5*stride,stride)-.5*stride;
	return .5-hex_dist(dot(a,a)<dot(b,b)?a:b);
}
void fragment(){
	if(optic==0){
		vec2 field=vec2(p.x*1.27,p.y)*7.6;
		float cell=tiles(field);
		float ripple=abs(length(p.xy*vec2(1.23,1.))-.82*burst);
		float arc=exp(-ripple*29.)*(1.-smoothstep(.67,.98,burst));
		float phase=sin(time*4.89)*.3+.7;
		float wave=(.5+.5*cos(11.*p.y+2.*p.x-time*6.))*phase;
		float reflection=smoothstep(.92,.998,sin(p.x*11.+p.y*5.6-time*6.31))*(1.-smoothstep(.48,.82,burst));
		float grid=1.-smoothstep(.012,.053,cell);
		float rim=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),2.74);
		float spot=pow(smoothstep(-.5,.39,p.y),2.);
		float stripes=pow(abs(cos(p.x*27.-p.y*3.-time*2.)),10.);
		vec3 ice=vec3(.101,1.36,1.092);
		vec3 amber=vec3(2.48,1.49,.47);
		ALBEDO=mix(ice,amber,smoothstep(.68,.95,wave)*.41+arc*.65);
		ALPHA=clamp(strength*(.041+grid*(.178+.481*wave)+.33*rim+.22*spot*stripes+arc*.83+reflection*(.07+.59*grid)),.0,.92);
	}else{
		vec2 uv=UV*2.-1.;
		float x=uv.x;
		float y=uv.y;
		float d=length(uv);
		float mask=1.-smoothstep(.734,1.,d);
		float crest=.123+.097*cos(5.6*x+time*15.);
		float peaks=.0;
		float body=.0;
		for(int i=0;i<4;i++){
			float h=float(i);
			float amp=crest*(.63+.44*h)*sin(17.*x+1.3*h-time*26.);
			float path=abs(y-amp-.081*(h-1.5));
			body+=exp(-path*8.4)*.291;
			peaks+=exp(-path*51.)*.89;
		}
		float halo=exp(-abs(d-.614)*22.)*.53;
		float ray=pow(max(.0,cos(atan(y,x)*18.-time*21.)),42.)*smoothstep(.31,.639,d);
		ALBEDO=mix(vec3(.202,.57,2.17),vec3(.871,.14,2.38),.5+.5*sin(x*6.+y*4.-time*9.));
		ALBEDO+=vec3(.31,1.76,1.45)*peaks;
		ALPHA=clamp(strength*(peaks+body+halo*.831+ray*.692)*mask,.0,1.);
	}
}
