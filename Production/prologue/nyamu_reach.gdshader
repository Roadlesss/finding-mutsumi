shader_type spatial;
stencil_mode write, compare_always, 7;
render_mode unshaded, cull_disabled;

// The MMD surface is from saki.blend by 很ying的哈呵. UV2 is a
// short nail chart on each distal phalanx. R is web / cuff occlusion,
// G is local blush and B fades the nail on the sides of the finger.
uniform vec4 base:source_color=vec4(1.);
uniform sampler2D pigment:source_color, filter_linear_mipmap, repeat_disable, hint_default_white;
uniform float strength=1.;
uniform bool portrait=false;

void fragment() {
	vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	vec3 v=normalize(VIEW);
	vec3 key=normalize(vec3(-.70,.52,.34));
	vec3 h=normalize(v+key);
	float ndl=dot(n,key);
	float ndv=clamp(dot(n,v),.0,1.);
	float ndh=clamp(dot(n,h),.0,1.);
	float edge=1.-smoothstep(.02,.24,ndv);
	float wrap=.72*smoothstep(-.46,.991,ndl)+.28*smoothstep(.132,.443,ndl);
	float occlusion=clamp(COLOR.r,0.,1.);
	float blush=clamp(COLOR.g,0.,1.);
	vec3 light=mix(vec3(.568,.267,.317),vec3(1.11,.891,.823),wrap);
	vec3 subsurface=mix(vec3(1.),vec3(1.021,.702,.717),blush);
	vec3 skin=texture(pigment,UV).rgb*base.rgb*light*subsurface;
	skin+=vec3(1.,.812,.776)*(.048*pow(ndh,20.)+.026*pow(ndh,66.));

	// A rounded nail bed and a pearl glint follow the pad through every
	// shape. Both stay on the same surface, including the little finger.
	vec2 q=UV2;
	q.x*=1.-.055*clamp(q.y,-1.,1.);
	float nail_dist=pow(pow(abs(q.x),2.52)+pow(abs(q.y),2.52),1./2.52);
	float aa=clamp(fwidth(nail_dist)*.72,.019,.14);
	float enamel=(1.-smoothstep(1.-aa,1.+aa,nail_dist))*smoothstep(.16,.81,COLOR.b);
	float tip=smoothstep(.54,.85,q.y+.09*q.x*q.x);
	float cuticle=smoothstep(.60,.98,nail_dist);
	vec3 polish=mix(vec3(.91,.246,.438),vec3(1.,.557,.738),.5+.45*q.y);
	polish=mix(polish,vec3(1.,.894,.842),.65*tip);
	polish*=mix(vec3(.64,.493,.586),vec3(1.12,1.038,.935),wrap);
	polish*=1.-.18*cuticle;
	vec2 gleam=(q-vec2(-.36,.28))*vec2(5.2,2.3);
	float shine=pow(ndh,66.)*.83+1.34*exp(-dot(gleam,gleam));
	vec2 pin=(q-vec2(-.31,-.26))*vec2(9.,12.);
	shine+=1.55*exp(-dot(pin,pin));
	polish+=vec3(1.,.927,.84)*shine;
	vec3 tone=mix(skin,polish,enamel);
	float fill=smoothstep(.19,.72,dot(n,normalize(vec3(1.,.4,.38))));
	tone+=.059*vec3(1.,.663,.495)*fill;
	tone*=mix(vec3(1.),vec3(.53,.338,.39),occlusion);
	tone*=mix(vec3(1.),vec3(.69,.505,.541),edge);
	tone+=vec3(.077,.046,.039)*pow(1.-ndv,3.)*smoothstep(.16,.79,n.x);
	ALBEDO=tone*(portrait?.716:.754)*strength;
}

