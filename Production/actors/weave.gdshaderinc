// Costume coordinates are in fitting units. Filter the stroke in screen space to
// keep fine hems during a close-up without flashing at platforming distances.
float seam(float d,float width) {
	float px=max(fwidth(d)*.6,.08);
	return 1.-smoothstep(width-px,width+px,abs(d));
}
float ribs(float cord,float freq){
	float u=cord/freq;
	return (.5+.5*cos(u*6.2831853))*(1.-smoothstep(.17,.83,fwidth(u)));
}
float step_range(float value, float lo, float hi){
	return smoothstep(lo-.45,lo+.45,value)*(1.-smoothstep(hi-.45,hi+.45,value));
}
vec3 old_gold(vec3 normal,vec3 eye){
	float glint=pow(max(dot(reflect(-eye,normal),normalize(vec3(.61,.66,.49))),0.),16.);
	float light=smoothstep(-.1,.62,normal.y+.48*normal.z);
	return mix(vec3(.32,.117,.039),vec3(.91,.626,.255),light)+glint*vec3(.65,.53,.41);
}
vec3 fabric(vec3 dye,vec3 s,float panel,vec3 normal,vec3 eye,float sunlight,bool plum) {
	float x=abs(s.x-1.4);
	float y=s.y;
	float z=s.z;
	float side=sign(s.x);
	float flatback=1.-smoothstep(-25.,-9.,z);
	float front=smoothstep(30.,45.,z);
	float u=atan(s.x,z-(plum?2.:16.));
	float fold=cos(u*12.);
	float c=0.;
	vec3 thread=vec3(.78,.64,.485);
	float w=clamp(fwidth(y),.1,2.5);
	if (panel==1.) {
		float cuffaxis=(y-605.5-.42*(x-149.))*.92;
		float arm=smoothstep(78.,106.,x);
		float knit=1.-smoothstep(21.3,24.4,x);
		knit*=front*(1.-smoothstep(745.,761.,y));
		vec3 ecru=vec3(.97,.861,.737)*(.942+.063*ribs(s.x+.012*(y-710.),3.));
		float neckline=y-(708.+1.02*x);
		ecru=mix(ecru,vec3(.504,.342,.305),.52*max(seam(neckline,1.),seam(neckline+5.,.54)));
		dye=mix(dye,ecru,knit);
		// Ribbed knit inside the jacket, dull brass teeth on two grosgrain bands.
		float zipper=x-25.4+.63*cos((y-687.)*.024);
		float tape=step_range(y,621.,788.)*front*(1.-smoothstep(2.92,3.5,abs(zipper)));
		float tooth=.36+.64*ribs(y,2.48);
		dye=mix(dye,vec3(.27,.166,.127),tape);
		dye=mix(dye,old_gold(normal,eye),tape*tooth*seam(zipper,1.16));
		float bound=front*step_range(y,623.,791.)*seam(zipper-4.9,.43);
		dye=mix(dye,vec3(.417,.29,.264),bound*.72);
		float side_y=y-641.+2.*cos(x*.04);
		float yoke=y-749.-.18*x;
		float join=abs(x-79.+.23*(y-745.));
		float topstitch=max(max(seam(yoke,.57)*flatback,seam(yoke+3.,.26)*flatback),max(seam(side_y,.55)*(1.-arm),seam(join,.74)*step_range(y,714.,794.)));
		float stitches=ribs(x+.33*y,2.7);
		dye=mix(dye,vec3(.454,.337,.303),topstitch*.72);
		dye=mix(dye,vec3(.997,.895,.776),max(seam(yoke-1.5,.49)*flatback,seam(join-1.6,.31))*stitches);
		float strap=arm*step_range(cuffaxis,10.,14.);
		dye=mix(dye,vec3(.63,.259,.311),strap*.96);
		dye=mix(dye,vec3(.392,.236,.251),max(seam(cuffaxis-20.,.69),seam(cuffaxis-2.,.7))*arm*.63);
		dye*=1.-.092*arm*step_range(cuffaxis,-15.,20.)*ribs(x+.4*y,2.75);
		float breeze=step_range(y,658.,763.)*step_range(x,34.,71.)*front;
		dye*=1.-.052*breeze*(.5+.5*cos((x+.13*y)*.33));
	} else if(panel==2.) {
		// The hem has a folded edge and a double line of tonal topstitching.
		float hem=y-(465.5+17.4*pow(sin(u),2.)+5.9*flatback);
		float seamline=abs(sin(5.*u+.021))*18.;
		dye*=mix(.867,1.075,smoothstep(-.5,.89,cos(10.*u+.3)));
		dye=mix(dye,vec3(.033,.027,.048),step_range(y,618.,643.));
		dye=mix(dye,vec3(.127,.106,.14),(.5+.5*ribs(y,2.6))*seam(seamline,.47)*step_range(y,480.,622.)*.79);
		dye=mix(dye,vec3(.144,.123,.15),max(seam(hem-5.,.73),seam(hem-8.,.4))*.73);
		float flap=y-548.-.21*(x-71.);
		float pocket=step_range(x,56.,104.)*front;
		dye=mix(dye,vec3(.015,.011,.022),seam(flap,1.4)*pocket);
		dye=mix(dye,vec3(.76,.36,.39),seam(flap-1.,.66)*pocket*step_range(s.x,75.,90.));
	} else if(panel==3. || panel==5.) {
		float binding=abs(x-(-.58*(y-703.))) -7.;
		float countour=panel==3.?max(seam(y-550.+.092*(x-70.),.85),seam(y-513.,.67)):seam(binding,.66);
		dye=mix(dye,vec3(.50,.304,.198),countour*.74);
		dye+=vec3(.011,.008,.011)*ribs(y+.42*x,1.6);
	} else if(panel==4.) {
		if(!plum){
			float sock=1.-smoothstep(117.,119.,y);
			float cloud=ribs(x+.22*z,2.86);
			float shade=exp(-pow((y-303.)*.038,2.));
			dye=mix(vec3(.994,.807,.722),vec3(.856,.493,.462),shade*.40);
			dye=mix(dye,vec3(.068,.042,.045),smoothstep(311.,320.,y));
			dye=mix(dye,vec3(.835,.735,.629)*(.91+.09*cloud),sock);
			dye=mix(dye,vec3(.371,.211,.147),max(seam(y-111.,.65),seam(y-113.6,.44))*.88);
		}
	} else if(panel==6.) {
		dye=old_gold(normal,eye);
	} else if(panel==11.) {
		// Tailored sleeve ribs run around the arm instead of a planar projection.
		float arm=smoothstep(66.,98.,x);
		float across=mix(x,.895*x+.44*(y-690.)+z*.11,arm);
		float lengthwise=.915*(y-574.)-.416*(x-168.);
		float narrow=ribs(across,3.65);
		float lace=step_range(lengthwise,-14.,6.);
		dye*=.937+.066*narrow;
		dye=mix(dye,vec3(.743,.588,.427),max(seam(lengthwise-12.,.75),seam(lengthwise-15.,.32))*arm*.94);
		dye=mix(dye,vec3(.54,.629,.497),step_range(lengthwise,-4.,1.)*arm*.77);
		dye*=1.-.085*lace*ribs(across,1.93);
	} else if(panel==12. || panel==13.) {
		// Velvet in the light, fine wale below the belt. Its weave follows the flared panels.
		float v=abs(u)*86.;
		float h=y-282.-1.77*fold;
		float key=step_range(y,657.,686.);
		dye*=.953+.054*ribs(v,1.51);
		dye=mix(dye,vec3(.102,.047,.037),key*.87);
		dye*=mix(.817,1.135,smoothstep(-.75,.64,cos(12.*u)))*(1.-key)+key;
		float straight=abs(sin(6.*u))*12.;
		float grain=.6+.4*ribs(h,2.6);
		dye=mix(dye,vec3(.068,.027,.021),seam(straight,.65)*.53*step_range(y,295.,647.));
		dye=mix(dye,vec3(.392,.219,.125),grain*max(seam(h-12.,.67),seam(straight-.85,.26)*step_range(y,295.,641.))*.74);
		dye=mix(dye,vec3(.217,.396,.283),step_range(h,4.,7.));
		dye=mix(dye,vec3(.859,.597,.284),max(seam(h-3.1,.39),seam(h-7.6,.44)));
		float bib=front*step_range(y,687.,765.);
		dye=mix(dye,vec3(.32,.157,.093),bib*(seam(x-34.5,.37)+seam(x-37.,.27))*grain);
	}
	float soft=smoothstep(-.27,.01,sunlight);
	float keylight=smoothstep(.425,.489,sunlight);
	return dye*mix(vec3(.71,.649,.73),vec3(1.),soft)*(.978+keylight*.056);
}
