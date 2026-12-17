shader_type canvas_item;
render_mode unshaded;
uniform float travel=-.5;
uniform vec2 span=vec2(430.,76.);
varying vec2 p;
void vertex(){p=VERTEX/span;}
void fragment(){
	float grit=fract(sin(dot(floor(p*vec2(921.,173.)),vec2(34.25,59.38)))*27819.37);
	float brush=.5+.5*sin(p.x*191.+p.y*47.+sin(p.x*11.)*3.);
	float line=abs(p.x+.09*p.y-travel);
	float flash=1.-smoothstep(.01,.17,line);
	COLOR.rgb=COLOR.rgb*(.91+.103*grit+.022*brush)+vec3(.98,.78,.34)*flash*.34*COLOR.a;
}
