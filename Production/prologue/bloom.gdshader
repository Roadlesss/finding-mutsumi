shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley;
uniform sampler2D blossom : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 face;
varying vec3 soft;
varying vec2 card_uv;
varying float winter;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float seed=INSTANCE_CUSTOM.w;
	vec3 radial=normalize(INSTANCE_CUSTOM.rgb*2.-1.);
	float t=TIME*1.288+dot(p,vec3(.421,.397,.612));
	vec3 wind=vec3(sin(t),.23*cos(t*1.35),.47*sin(t*1.354))*(.046+.012*seed);
	float pitch=seed*11.116+.164*sin(t*.87);
	vec2 uv=mat2(vec2(cos(pitch),sin(pitch)),vec2(-sin(pitch),cos(pitch)))*VERTEX.xy;
	vec3 x=normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 y=normalize(INV_VIEW_MATRIX[1].xyz);
	float scale=length(MODEL_MATRIX[0].xyz);
	vec3 pos=p+scale*(x*uv.x+y*uv.y)+wind;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(pos,1.)).xyz;
	vec3 normal=normalize(radial+.761*vec3(.0,1.,.01));
	NORMAL=normalize((inverse(MODEL_MATRIX)*vec4(normal,0.)).xyz);
	face=normal;
	soft=normalize(vec3(.237,.788,.19)+radial);
	float tile=floor(seed*15.997);
	card_uv=(UV+vec2(mod(tile,4.),floor(tile/4.)))*.25;
	winter=clamp(.447+.33*radial.y+.116*sin(1.846*p.z+p.x)+.18*seed,.0,1.);
}
void fragment(){
	vec4 paint=texture(blossom,card_uv);
	float contour=1.-smoothstep(.428,.493,length(UV-.5));
	ALPHA=clamp(paint.a*contour*1.092,.0,.964);
	ALPHA_SCISSOR_THRESHOLD=.264;
	vec3 shade=mix(vec3(.709,.323,.526),vec3(1.,.911,.895),winter);
	vec3 pulse=paint.rgb*shade;
	vec3 local=normalize(soft+vec3((UV-.5)*.38,.0));
	NORMAL=normalize(mat3(VIEW_MATRIX)*(face+local*.548));
	ALBEDO=pulse;
	BACKLIGHT=vec3(1.,.66,.76)*.43*pulse;
	EMISSION=pulse*.153+vec3(.043,.014,.025)*(1.-winter);
	ROUGHNESS=.956;
	SPECULAR=.132;
}
