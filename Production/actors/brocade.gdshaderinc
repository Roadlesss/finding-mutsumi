// Coordinate convention of the sewn panels: UV.xy = rest x/y, UV2.x = rest z
// plus the finish code, UV2.y = visibility loss in the 10/32 mm Embree bake.
// Rest-space gradients keep pattern scale on the garment during animation.
uniform int bolt=0;
uniform vec3 undertone=vec3(.55,.49,.71);
uniform sampler2D relief : repeat_enable,filter_linear_mipmap_anisotropic;
varying float cloth_gloss;
varying float thread_gold;
varying float pile;
float stitch_line(float x,float width){
	float px=clamp(.58*fwidth(x),.024,2.);
	return (1.-smoothstep(width-px,width+px,abs(x)))*min(1.,width/px);
}
float marks(float x,float period){
	float gap=.5+cos(x*6.2831853/period)*.7;
	return mix(smoothstep(.04,.53,gap),.63,smoothstep(.28,.75,fwidth(x)/period));
}
vec3 sew_finish(vec3 p,float sel){
	// x = raised thread, y = gilt, z = eyelet. Measurements in millimetres.
	float thread=0.,gilt=0.,openwork=0.;
	float obl=atan(p.x,(p.z-.5)*1.3);
	if(sel>.5 && sel<1.5){
		float a=obl*36.;
		float scallop=5.1*cos(a)+.94*cos(2.*a);
		float h=p.y-599.-scallop*.63;
		float angle=atan(sin(a),cos(a));
		vec2 d=vec2(angle*5.116,h);
		float r=length(d);
		float rosette=r-3.36-.77*cos(atan(d.x,d.y)*6.);
		thread=stitch_line(rosette,.78)+stitch_line(h+7.3,.58);
		openwork=(1.-smoothstep(1.34,2.39,r))+.94*(1.-smoothstep(.42,1.08,abs(rosette+1.42)));
	}else if(sel>1.5 && sel<2.5){
		thread=marks(p.y+.44*p.x+.76*p.z,3.66);
	}else if(sel>2.5 && sel<3.5){
		float h=p.y-4.11*sin(4.*obl+.26)-2.52*cos(7.*obl-.46)-1.97*cos(18.*obl);
		thread=max(stitch_line(h-685.1,.63),stitch_line(h-688.6,.51))*marks(obl*177.,3.72);
		thread+=stitch_line(h-612.,.66)*marks(obl*207.,3.16);
	}else if(sel>3.5 && sel<4.5){
		float h=p.y+.22*cos(p.x*.2);
		thread=max(stitch_line(h-914.,.64),stitch_line(h-910.5,.55))*marks(obl*122.,3.26);
	}else if(sel>4.5 && sel<5.5){
		float edge=511.+242.*pow(max(0.,.5+.5*cos(obl-.62)),2.02);
		float h=p.y-edge;
		float phi=obl*38.;
		float sway=4.32*sin(phi);
		float bar=stitch_line(h-46.-sway,.84);
		float vine=stitch_line(h-46.+sway,.51);
		float leaf=smoothstep(.18,.84,abs(sin(phi)));
		float seed=stitch_line(h-46.,1.83)*leaf;
		float piping=stitch_line(h-55.,.60)*marks(obl*174.,3.44);
		gilt=clamp(.93*bar+.63*vine+.83*seed+.83*piping,0.,1.)*smoothstep(23.,32.,h);
	}else if(sel>6.5 && sel<7.5){
		gilt=max(stitch_line(p.y-978.,.62),stitch_line(p.y-1046.,.62))*marks(obl*97.,3.6);
	}else if(sel>7.5 && sel<8.5){
		gilt=.66+.25*cos(p.x*1.3+p.y*1.87);
	}else if(sel>9.5 && sel<10.5){
		thread=.77*marks(p.y,3.94);
	}else if(sel>10.5 && sel<11.5){
		thread=.39*marks(p.y+.29*p.x,4.67);
	}else if(sel>11.5 && sel<12.5){
		thread=marks(.97*p.y+.84*abs(p.x)-.67*p.z,3.52);
	}else if(sel>12.5 && sel<13.5){
		float y=p.y-1.70*(pow(p.x/56.,2.)-.5);
		thread=marks(p.x,3.15)*max(stitch_line(y-955.8,.59),stitch_line(y-952.4,.47));
	}else if(sel>13.5 && sel<14.5){
		float rib=obl*746.;
		if(abs(p.x)>128. && p.y>817.)rib=2.31*(p.x-.35*p.z);
		thread=(.53+.43*cos(rib))*mix(.52,.19,smoothstep(1.37,4.,fwidth(rib)));
	}else if(sel>14.5 && sel<15.5){
		float y=p.y-(1.30*cos(3.*obl)+.87*sin(4.*obl)-6.*smoothstep(-.2,.8,-cos(obl)));
		thread=max(stitch_line(y-823.,.56),stitch_line(y-819.5,.48))*marks(obl*119.,3.61);
	}else if(sel>15.5 && sel<16.5){
		float angle=atan(p.x,(p.z-3.)*1.18);
		float y=p.y-1.54*sin(3.*angle);
		thread=.47*max(stitch_line(y-441.,.73),stitch_line(y-445.,.58))*marks(angle*196.,3.31);
	}else if(sel>16.5 && sel<17.5){
		thread=.52*stitch_line(p.y-994.,.64)*marks(obl*95.,3.59);
	}else if(sel>17.5 && sel<18.5){
		thread=.65*max(stitch_line(p.y-1035.,.54),stitch_line(p.y-991.,.57))*marks(obl*102.,3.46);
	}else if(sel>19.5 && sel<20.5){
		float bias=p.y+.85*cos(2.*obl)+1.21*cos(obl);
		thread=.56*max(stitch_line(bias-1018.,.65),stitch_line(bias-989.,.52))*marks(obl*102.,3.67);
	}else if(sel>20.5 && sel<21.5){
		thread=marks(p.y+sign(p.x)*1.58,3.17);
	}else if(sel>21.5 && sel<22.5){
		float t=p.y+abs(p.x)*.29;
		thread=max(stitch_line(t-978.,.63),stitch_line(t-983.,.53))*marks(obl*249.+p.z*.45,3.8);
	}else if(sel>22.5 && sel<23.5){
		thread=marks(obl*99.+p.y*.69,3.8);
	}else if(sel>23.5 && sel<24.5){
		float y=p.y-1246.-.0017*p.x*p.x;
		thread=stitch_line(y-4.,.55)*marks(p.x,3.75);
	}
	return clamp(vec3(thread,gilt,openwork),vec3(0.),vec3(1.));
}
