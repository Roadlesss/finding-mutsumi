shader_type canvas_item;
render_mode blend_add;
uniform float fade=0.;
uniform float stripe=0.;
uniform float after_dark=0.;
uniform float crossed=0.;
uniform float pulse=0.;
void fragment(){
	vec2 p=UV;
	float inside=smoothstep(.0,.108,p.x)*(1.-smoothstep(.875,.992,p.x));
	float roll=p.x-.157*p.y;
	float sheen=exp(-126.*pow(roll-(stripe*1.693-.36),2.));
	float scan=1.-smoothstep(.032,.096,abs(p.y-stripe*1.451+.17));
	float shimmer=.164+.114*sin((p.x+p.y*.26)*21.-TIME*2.1);
	float line=1.-smoothstep(.0,.079,abs(p.y-.487));
	float hit=(1.-smoothstep(crossed-.045,crossed+.051,p.x))*line*crossed;
	float seam=(1.-smoothstep(.009,.062,min(abs(.06-p.y),abs(.94-p.y))))*shimmer;
	vec3 hue=mix(vec3(1.,.832,.623),vec3(.538,.923,.776),after_dark);
	float glow=mix(.413*sheen+.241*seam,.112*scan+.105*sheen+.042*pulse,after_dark);
	COLOR=vec4(hue,(glow+.774*hit)*fade*inside);
}
