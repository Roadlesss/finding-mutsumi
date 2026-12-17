shader_type spatial;
render_mode unshaded;
uniform float seconds=0.;
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 r=reflect(-VIEW,n);
	vec2 q=UV*2.-1.;
	float d=length(q);
	float a=atan(q.y,q.x);
	float iris=d*(.94+.05*cos(a*7.+.1));
	vec3 c=vec3(.002,.012,.032);
	c+=vec3(.007,.071,.097)*smoothstep(.56,.57,iris);
	c+=vec3(.029,.132,.125)*smoothstep(.68,.92,d);
	c*=.68+.33*sin(49.*d);
	float light=smoothstep(.76,1.,sin(27.*q.x+6.*q.y-r.x*3.));
	float flare=max(0.,.32-length(q-vec2(.21,.46)))*2.;
	float pane=q.x-q.y*.41-.085*sin(seconds*.46)+.25*r.x;
	float band=smoothstep(.18,.2,pane)-smoothstep(.35,.36,pane);
	band+=(smoothstep(.39,.4,pane)-smoothstep(.55,.57,pane))*.69;
	float mask=step(.08,abs(q.y-.08));
	c+=mix(vec3(.034,.106,.11),vec3(.119,.265,.306),mask)*band+vec3(.078,.102,.145)*light*flare;
	c+=vec3(.22,.062,.153)*smoothstep(.51,.525,d)*(1.-smoothstep(.525,.532,d));
	c+=vec3(.17,.39,.426)*smoothstep(.876,.90,d)*(1.-smoothstep(.9,.921,d));
	c+=vec3(.525,.95,.85)*(1.-smoothstep(.035,.043,length(q-vec2(.37,-.24))));
	c+=vec3(.475,.224,.247)*(1.-smoothstep(.047,.067,length(q-vec2(-.48,.25))));
	ALBEDO=c;
}
