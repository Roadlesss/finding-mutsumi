shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Stretched cloth on a backlit circular flat. Occlusion from the timbers
// behind the scrim is only visible in the amber penumbra, not the hot spot.
varying vec3 p;
void vertex(){p=VERTEX;}
float plaid(float a,float width){
	float dist=abs(fract(a)-.5);
	return 1.-smoothstep(width,width+.022+fwidth(a),dist);
}
void fragment(){
	vec2 uv=p.xz/9.013;
	float r=length(uv);
	float fall=clamp(.59-uv.y*.44-r*.31,.0,1.);
	float core=exp(-2.846*dot(uv-vec2(.01,.23),uv-vec2(.01,.23)));
	float seam=plaid(p.x/1.506+.114,.031)+plaid(p.z/5.+.578,.018)*.83;
	seam+=.248*plaid((p.x-.162*p.z)/1.506+.167,.031)*step(-.1,uv.y);
	float twill=.991+.012*sin(p.x*79.)*cos(p.z*11.4)+.007*sin(187.*p.z);
	vec3 c=mix(vec3(.83,.099,.008),vec3(3.278,1.336,.298),pow(fall,.678));
	c+=core*vec3(3.646,2.64,1.077);
	c*=1.-.39*smoothstep(.859,1.,r);
	c*=1.-.29*clamp(seam,.0,1.)*(.23+.77*smoothstep(.4,.96,r));
	c+=vec3(.667,.22,.0)*smoothstep(.991,1.,r);
	ALBEDO=c*twill;
}