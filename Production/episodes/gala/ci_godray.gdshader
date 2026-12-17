shader_type spatial;
// Integrate only the lit length between this light's back face and the closest
// opaque pixel. The shutter, actors, piano, floor and rail all cut the volume.
render_mode blend_add,cull_front,unshaded,depth_draw_never,depth_test_disabled,shadows_disabled,fog_disabled;
uniform sampler2D depth_texture : hint_depth_texture,repeat_disable,filter_nearest;
uniform vec3 tint:source_color=vec3(1.,.764,.421);
uniform vec2 opening=vec2(.174,1.638);
uniform float gain=.33;
uniform float movement=1.;
uniform float crisp=1.;
varying vec3 eye;
varying vec3 end_point;

void vertex(){
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	end_point=VERTEX;
}

void fragment(){
	float z=textureLod(depth_texture,SCREEN_UV,0.).r;
	vec4 opaque=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float reach=length(opaque.xyz)/max(.00001,abs(opaque.w));
	float far_face=length(VERTEX);
	vec3 line=end_point-eye;
	float k=opening.x-opening.y;
	float r=mix(opening.y,opening.x,.5+eye.y);
	float a=dot(line.xz,line.xz)-k*k*line.y*line.y;
	float b=dot(eye.xz,line.xz)-k*r*line.y;
	float c=dot(eye.xz,eye.xz)-r*r;
	float det=max(.0,b*b-a*c);
	float side=(-b-sqrt(det))/((abs(a)<.00001)? .00001:a);
	float div=abs(line.y)<.00001?.00001:line.y;
	float cap=min((.5-eye.y)/div,(-.5-eye.y)/div);
	float begin=max(max(.0,cap),side);
	float finish=min(1.,reach/max(far_face,.001));
	float span=finish-begin;
	if(span<=.0)discard;
	vec3 p=eye+line*(begin+span*.5);
	float h=clamp(p.y+.5,.0,1.);
	float radius=max(.01,mix(opening.y,opening.x,h));
	vec2 radial=p.xz/radius;
	float s=length(radial);
	float shell=smoothstep(.0,.09,h)*(1.-smoothstep(.958,1.,h));
	float chord=span*far_face/max(.28,2.*radius);
	float dist=clamp(chord,.0,1.5);
	float t=TIME*movement;
	float ribbon=.887+.065*sin(dot(radial,vec2(38.3,8.8))+.318*t)+.043*cos(dot(radial,vec2(112.,26.))+.074*t);
	float falloff=exp(-s*s*(1.67+crisp*1.43));
	float edge=(1.-smoothstep(.0,1.,s))*(.28+.18*sin(h*3.2));
	float body=(.23+.375*h+.663*h*h)*(falloff+edge);
	float fade=smoothstep(.21,1.582,(begin+.52*span)*far_face);
	ALBEDO=tint;
	ALPHA=min(.887,gain*dist*fade*shell*ribbon*body);
}
