shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform float time0=0.;
uniform float bell=0.;
uniform float lit=0.;
uniform vec2 eye;
void fragment(){
	vec2 uv=(floor(UV*vec2(480.,270.))+.5)/vec2(480.,270.);
	vec3 c=texture(TEXTURE,uv).rgb;
	vec2 centre=mix(eye,vec2(.5,.475),lit);
	float shade=1.-smoothstep(.132,.727,length((uv-centre)*vec2(.973,1.02)));
	float p=uv.x-.287*uv.y;
	float light=smoothstep(.39,.953,cos(23.*p+.184*sin(time0*.832)));
	float beam=light*light*(.57+.39*sin(67.*p+time0*.77))*(1.-uv.y*.861);
	float dust=.012*mod(floor(uv.x*480.)+floor(uv.y*270.),2.);
	c*=mix(vec3(.563,.673,.736),vec3(1.071,1.067,.968),.54+.46*shade);
	c+=vec3(.113,.09,.046)*beam+vec3(.013,.009,.041)*(1.-shade)+dust;
	c+=.045*vec3(1.,.88,.48)*bell;
	c=clamp(c,vec3(.0),vec3(1.));
	COLOR=vec4(c,1.);
}
