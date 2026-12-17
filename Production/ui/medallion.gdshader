shader_type canvas_item;
render_mode unshaded;
uniform float phase;
uniform vec4 metal:source_color=vec4(1.,.78,.36,1.);
uniform bool sealed;
uniform int reel=1;
uniform float shimmer=0.;
uniform float darkness=0.;

#define A_AT(P) texture(TEXTURE, clamp((P),vec2(.0001),vec2(.9999))).a
varying vec4 pin_tint;
void vertex(){pin_tint=COLOR;}
void fragment(){
	// All artwork is native alpha. Leave a small guard for the relief's cast shadow.
	vec2 u=(UV-vec2(.496,.487))*1.123+.5;
	vec2 q=u-vec2(.013,.033);
	float shade=(4.*A_AT(q) + 
		A_AT(q+vec2(.021,.021)) + A_AT(q+vec2(.021,-.021)) +
		A_AT(q+vec2(-.021,.021)) + A_AT(q-vec2(.021,.021)) +
		A_AT(q+vec2(.031,0.)) + A_AT(q-vec2(.031,0.)) +
		A_AT(q+vec2(0.,.029)) + A_AT(q-vec2(0.,.029)))/12.;
	float contact=A_AT(u-vec2(.004,.011));
	vec4 sampled=texture(TEXTURE,clamp(u,vec2(.001),vec2(.999)));
	sampled.a*=1.-step(.50,max(abs(u.x-.5),abs(u.y-.5)));
	vec3 pic=sampled.rgb;
	vec3 f=vec3(.299,.587,.114);
	float L=dot(f,pic);
	if(sealed){
		// Embossing and highlights stay secret until the actual unlock.
		pic=vec3(34.,32.,38.)/255.;
	}else{
		float glimmer=abs(u.x+.29*u.y-(fract(phase*.356)*1.97-.33));
		float catchlight=shimmer*(1.-smoothstep(.015,.22,glimmer))*(.35+.94*L);
		pic=mix(pic,vec3(L)*metal.rgb,.76*darkness);
		pic+=mix(metal.rgb,vec3(1.),.69)*catchlight*.78;
	}
	float shadow=(.33*shade+.25*contact)*(1.-sampled.a);
	float alpha=sampled.a+shadow;
	vec3 ink=mix(vec3(.044,.025,.016),vec3(.011,.022,.04),float(reel==6 || reel==9));
	COLOR=pin_tint*vec4((pic*sampled.a+ink*shadow)/max(alpha,.00001),alpha);
}
