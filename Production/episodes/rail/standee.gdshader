shader_type spatial;
stencil_mode write, compare_always, 7;
render_mode unshaded,cull_disabled,depth_draw_opaque,fog_disabled;
#include "res://episodes/rail/paper_matte.gdshaderinc"
uniform sampler2D print_image:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec2 outline=vec2(.0);

uniform float depth=0.;
uniform float highlight=0.;
uniform float margin=.02;
uniform vec3 warm:source_color=vec3(1.,.957,.909);



float alpha_at(vec2 uv){
	if(any(lessThan(uv,vec2(.0)))||any(greaterThan(uv,vec2(1.))))return 0.;
	return textureLod(print_image,uv,0.).a;
}


// A prefiltered alpha field connects thin strands of hair to the die cut.
// Keep the printed image in the sharper sampling path below.
float stock_at(vec2 uv){
	if(any(lessThan(uv,vec2(.0)))||any(greaterThan(uv,vec2(1.))))return 0.;
	return min(1.,textureLod(print_image,uv,1.65).a*2.8);
}
void fragment(){
	vec2 uv=(UV-margin)/(1.-margin*2.);
	vec2 edge=clamp(fwidth(uv)*5.1,vec2(.002),vec2(.021,.011));
	if(outline.y>0.){
		edge=outline;
		uv=UV*(vec2(1.)+2.*edge)-edge;
	}
	float inside=alpha_at(uv);
	float backing=inside;
	if(inside<.85){
		if(depth>.01&&depth<.99&&inside<.01)discard;
		for(int j=0;j<24;j++){
			float a=float(j)*.2617993878;
			vec2 off=vec2(cos(a),sin(a))*edge;
			backing=max(backing,stock_at(uv+off));
			if(j%2==0)backing=max(backing,stock_at(uv+off*.54));
		}
	}
	if(backing<.273)discard;
	vec3 paper=vec3(1.,.982,.94);
	vec3 ink=vec3(.003035,.003035,.00402);
	vec3 gold=vec3(.80695,.4793,.07036);
	vec3 spine=mix(vec3(.319,.141,.041),vec3(.668,.501,.379),.6+.31*sin(depth*18.));
	vec4 pigment=texture(print_image,uv,-.61);
	if(any(lessThan(uv,vec2(.0)))||any(greaterThan(uv,vec2(1.))))pigment.a=0.;
	float least=inside;
	vec2 probe=max(edge,vec2(.001));
	least=min(least,min(alpha_at(uv+vec2(probe.x,0.)),alpha_at(uv-vec2(probe.x,0.))));
	least=min(least,min(alpha_at(uv+vec2(0.,probe.y)),alpha_at(uv-vec2(0.,probe.y))));
	vec3 dye=paper_matte(pigment.rgb,1.-smoothstep(.57,.978,least))*warm;


	vec3 printed=mix(paper,dye,smoothstep(.12,.68,pigment.a));
	if(!FRONT_FACING){
		vec2 q=(uv-.5)*vec2(.625,1.);
		float v=length(q*vec2(1.62,1.));
		float score=smoothstep(.481,.504,fract((q.x+q.y*.5)*41.));
		vec3 back=mix(vec3(.011,.018,.036),vec3(.026,.034,.071),score);
		float line=1.-smoothstep(.003,.007,abs(v-.143));
		line+=1.-smoothstep(.001,.003,abs(v-.163));
		line+=1.-smoothstep(.0,.004,abs(v-.178));
		float a=atan(q.x,q.y+.0001);
		line+=1.-smoothstep(.029,.031,v*(1.-.771*pow(abs(cos(a*2.)),5.)));
		printed=mix(paper,mix(back,gold,clamp(line,.0,1.)),inside);
	}
	ALBEDO=(depth<.01&&FRONT_FACING)||(depth>.99&&!FRONT_FACING)?printed:spine;
	EMISSION=vec3(.262,.169,.077)*highlight;
}
