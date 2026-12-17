shader_type canvas_item;
render_mode unshaded;
#include "res://episodes/rail/paper_matte.gdshaderinc"

uniform float alpha_scale : hint_range(0,1) = 1.0;
uniform float edge_pixels = 2.5;
uniform float resting = 0.0;
void fragment(){
	vec2 uv = UV;
	vec4 art = texture(TEXTURE, uv);
	vec2 span = max(fwidth(uv),TEXTURE_PIXEL_SIZE*.55);
	float lo = art.a;
	float hi = art.a;
	float mask = 0.;
	// Distance at screen resolution, so 1080p and 21:9 have the same trim.
	// A separate contact shadow follows the alpha silhouette, never a rectangle.
	for(int i=0;i<12;i++){
		float theta = float(i)*.52359877;
		vec2 q = span * vec2(cos(theta),sin(theta));
		float alpha = texture(TEXTURE,uv + q*edge_pixels).a;
		lo=min(lo,alpha);
		hi=max(hi,alpha);
		hi=max(hi,texture(TEXTURE,uv + q*(edge_pixels*.5)).a);
		if(i%3==0)mask+=.25*texture(TEXTURE,uv+span*vec2(-7.,-3.)+q*3.5).a;
	}
	float detail = smoothstep(.12,.87,art.a);
	float paper = smoothstep(.19,.76,hi);
	vec3 ink=paper_matte(art.rgb,1.-smoothstep(.64,.996,lo));
	vec3 white = vec3(1.,.992,.956);
	vec3 dye = mix(white,ink,detail)*(1.-resting*.086);
	float shade = mask * (1.-paper) * .42;
	vec3 color = (paper*dye+shade*vec3(.074,.032,.073))/max(.001,paper+shade);
	COLOR=vec4(color,(paper+shade)*alpha_scale);
}
