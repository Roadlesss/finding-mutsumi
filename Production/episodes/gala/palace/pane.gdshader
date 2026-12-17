shader_type spatial;
render_mode cull_disabled,blend_add,depth_draw_never,unshaded,shadows_disabled;
uniform sampler2D sheet_tone:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D sheet_normal:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D sheet_rough:filter_linear_mipmap,repeat_enable;
varying vec3 local;
void vertex(){local=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 q=local.zy*vec2(.176,.214);
	float wear=texture(sheet_rough,q).r;
	float glint=texture(sheet_tone,q).r;
	vec3 grain=texture(sheet_normal,q).xyz-.5;
	vec3 n=normalize(vec3(sign(local.x),0.,0.)+grain*.0087);
	vec3 sight=normalize(local-CAMERA_POSITION_WORLD);
	vec3 ray=reflect(sight,n);
	float depth=1.-abs(dot(n,sight));
	float t=(5.623-local.y)/(abs(ray.y)>.015?ray.y:.015);
	vec2 off=(local+t*ray).xz;
	vec2 plaza=vec2(off.x,mod(off.y+17.281,9.64)-4.82);
	float alive=step(.0,t)*smoothstep(.006,.149,abs(ray.y));
	float radius=length(plaza);
	float corona=1.-smoothstep(.0,1.768,abs(radius-.631));
	float lamp=(1.-smoothstep(.044,2.712,radius))*.272;
	vec3 copper=vec3(1.,.558,.207);
	vec3 amber=copper*alive*(lamp+corona*.061)*.107;
	vec3 pane=vec3(.062,.092,.167)*(.193+pow(depth,2.)*.684);
	ALBEDO=(pane+amber)*(.796+.36*wear+.129*glint);
	ALPHA=.418;
}
