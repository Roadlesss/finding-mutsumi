shader_type canvas_item;
render_mode unshaded;
uniform sampler2D image:hint_screen_texture,filter_linear;
uniform float rolling=0.;
uniform float opacity=1.;
float noise(vec2 v){return fract(52.982*.999*fract(dot(v,vec2(.06711056,.00583715))));}
void fragment(){
	vec2 p=SCREEN_UV;
	vec3 c=texture(image,p).rgb;
	vec2 v=2.*p-1.;
	float l=dot(c,vec3(.268,.633,.099));
	vec3 lifted=mix(vec3(.026,.021,.057),vec3(.99,.895,.717),smoothstep(.07,1.,l));
	c=mix(c,lifted,.076);
	c=mix(c,vec3(c.r*1.057,c.g*1.014,c.b*.934),smoothstep(.2,.84,l)*.55);
	c*=1.-.243*smoothstep(.28,1.9,dot(v,v));
	c+=(noise(FRAGCOORD.xy+floor(rolling*18.))-.5)*.024;
	COLOR=vec4(c,opacity);
}
