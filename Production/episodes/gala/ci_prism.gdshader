shader_type spatial;
render_mode blend_add,cull_disabled,unshaded,depth_draw_never,fog_disabled,shadows_disabled;
uniform vec3 honey : source_color =vec3(1.0,.826,.502);
uniform float gain=1.;
uniform float movement=1.;
varying vec4 flash;

void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float phase=INSTANCE_CUSTOM.r*6.283185;
	float t=TIME*movement;
	float beat=.5+.5*sin(t*(1.25+.416*INSTANCE_CUSTOM.g)+phase);
	float pulse=pow(clamp(beat,0.,1.),8.);
	float s=INSTANCE_CUSTOM.b;
	s*=.476+.894*pulse;
	vec3 eye=(VIEW_MATRIX*vec4(p,1.)).xyz;
	float fade=smoothstep(.23,1.85,-eye.z);
	eye.z+=.045;
	eye.xy+=VERTEX.xy*s;
	flash=vec4(phase*.051+.17+.014*cos(t),
		(.17+1.4*pulse)*gain*fade,INSTANCE_CUSTOM.a,beat);
	POSITION=PROJECTION_MATRIX*vec4(eye,1.);
}

void fragment(){
	vec2 a=UV*2.-1.;
	float c=cos(flash.x),s=sin(flash.x);
	a=mat2(vec2(c,s),vec2(-s,c))*a;
	float r2=dot(a,a);
	vec2 p=abs(a);
	float ray=exp(-p.y*83.-p.x*4.16)+exp(-p.x*68.-p.y*3.35);
	float crown=exp(-r2*4.1)*.096+exp(-r2*38.)*.384;
	float diamond=1.-smoothstep(.004,.009,r2);
	float second=exp(-abs(p.x-p.y)*69.-(p.x+p.y)*5.);
	ray+=.23*second;
	vec3 color=mix(honey,vec3(.73,.88,1.),flash.z);
	ALBEDO=color*(crown+ray+diamond*1.38)*2.34;
	ALPHA=flash.y*(1.-smoothstep(.66,1.,r2));
}
