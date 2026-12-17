shader_type canvas_item;
uniform sampler2D frame:hint_screen_texture,filter_linear,repeat_disable;
uniform float amount;
uniform float flash;
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 v=uv-.5;
	float gate=smoothstep(.441,.445,max(abs(v.x),abs(v.y)));
	float r=dot(v,v);
	float edge=smoothstep(.072,.405,r);
	vec3 raw=texture(frame,uv).rgb;
	vec2 rim=v*edge*.0016;
	vec3 film=vec3(texture(frame,uv+rim).r,raw.g,texture(frame,uv-rim).b);
	float lightness=dot(film,vec3(.26,.62,.12));
	film=mix(vec3(lightness),film,1.08);
	film=film*vec3(1.037,1.016,1.006)+vec3(.007,.005,.003);
	film=(film-.42)*1.095+.42;
	film*=1.-edge*.37;
	film=mix(film,vec3(.019,.037,.056),gate*.967);
	float copper=1.-smoothstep(.00001,.0011,abs(max(abs(v.x),abs(v.y))-.444));
	film+=vec3(.61,.45,.23)*copper;
	vec3 result=mix(raw*(1.-edge*.09),film,amount);
	COLOR=vec4(mix(result,vec3(1.,.97,.89),flash*.57),1.);
}
