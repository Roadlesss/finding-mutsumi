shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_back,diffuse_burley,specular_schlick_ggx;
uniform sampler2D tooth:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D glaze:filter_linear_mipmap,repeat_enable;
uniform float locks=0.;
uniform vec3 cue=vec3(0.);
varying vec3 bell_local;
varying vec2 qglass;
void vertex(){bell_local=VERTEX;qglass=vec2(VERTEX.x+.31*VERTEX.z,VERTEX.y-.53*VERTEX.z)*2.12;}
void fragment(){
	vec2 streak=texture(tooth,qglass).xy*2.-1.;
	float clear=texture(glaze,qglass).r;
	vec3 n=normalize(NORMAL+vec3(streak,.0)*.048);
	NORMAL=n;
	ROUGHNESS=.085+.047*clear;
	SPECULAR=.591;
	CLEARCOAT=.61;
	CLEARCOAT_ROUGHNESS=.184;
	vec3 ray=reflect(-VIEW,n);
	float fresnel=pow(1.-max(0.,dot(VIEW,n)),2.5);
	float night=smoothstep(.53,.84,ray.y);
	float sill=smoothstep(.51,.74,ray.y)*smoothstep(.12,.22,-ray.x)*smoothstep(.79,.56,-ray.x);
	sill*=1.-.47*smoothstep(.93,1.,cos(34.*ray.x));
	float star=pow(max(0.,dot(n,normalize(vec3(-.57,.48,.69)))),1000.);
	ALBEDO=mix(vec3(.48,.78,.74),vec3(.97,.92,.63),night)+vec3(.6,.92,1.)*sill+star*3.;
	EMISSION=ALBEDO*.247;
	ALPHA=clamp(.027+fresnel*.434+.272*sill+star,.0,.817);
	// The return beat contracts onto the front brass catch. The etch is
	// in bell coordinates and never stays behind in front of the camera.
	if (bell_local.z>.04){
		vec2 p=vec2(atan(bell_local.x,bell_local.z)*.178,bell_local.y-.048);
		float d=length(p);
		float width=max(.0011,.72*fwidth(d));
		float answer=1.-smoothstep(width,width*2.,abs(d-.019-.064*(1.-cue.x)));
		float knock=1.-smoothstep(width,width*2.,abs(d-.020-.059*(1.-cue.y)));
		float beat=answer*smoothstep(.0,.21,cue.x)+cue.z*(1.-smoothstep(.015,.044,d));
		vec3 flash=vec3(1.,.57,.18)*beat+vec3(.46,1.,.73)*knock*cue.y;
		float etch=0.;
		for(int i=0;i<3;i++){
			float side=i==1?1.:-1.;
			float f=float(i);
			vec2 q=vec2(p.x-side*(.062+.039*f),p.y+.026);
			float v=q.y*80.;
			float fold=abs(fract(v*.5+f*.33)-.5);
			float path=q.x*side-.32*q.y-.016*fold+.004*sin(v*.63+f);
			float fracture=abs(path);
			if(q.y>.045 && q.y<.078)fracture=min(fracture,abs(q.x*side+.27*(q.y-.045)-.021));
			etch+=step(f+.5,locks)*(1.-smoothstep(.00048,width*1.34,fracture))
				*smoothstep(.0,.009,q.y)*(1.-smoothstep(.081+.023*f,.099+.023*f,q.y));
		}
		ALPHA=clamp(ALPHA+.68*etch+.77*max(flash.r,flash.g),.0,.94);
		EMISSION+=flash*1.21+vec3(.79,.69,.4)*etch;
	}
}
