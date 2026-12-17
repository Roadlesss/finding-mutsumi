shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform sampler2D base:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grooves:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D roughness:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D occlusion:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D metal:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 color:source_color;
uniform vec2 repeat_size;
uniform float chemistry;
uniform float deck=0.;
uniform float reflectance;
uniform float grain;
uniform float polish;
instance uniform float cold_work=0.;
instance uniform float flight_deck=0.;
varying vec3 local;
varying vec2 plate;
varying vec3 side;
varying vec3 ix;
varying vec3 iy;
varying vec3 iz;
void vertex(){
	// Keep the brushed grain attached to the rotating gimbals.
	local=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	side=NORMAL;
	plate=MODEL_MATRIX[3].xz;
	ix=normalize(MODELVIEW_MATRIX[0].xyz);
	iy=normalize(MODELVIEW_MATRIX[1].xyz);
	iz=normalize(MODELVIEW_MATRIX[2].xyz);
}
void fragment(){
	vec3 n=abs(side);
	vec2 uv=local.xy;
	vec3 u=ix;
	vec3 v=iy;
	if(n.y>n.x && n.y>n.z){uv=local.xz;v=iz;}
	else if(n.x>n.z){uv=local.zy;u=iz;}
	uv/=repeat_size;
	// A plate is fixed to its own point in the rolling stock, including
	// mirrored leaves and draw-instanced service hatches.
	uv+=flight_deck*plate*vec2(.27361,.06923);
	vec3 pigment=texture(base,uv).rgb;
	vec2 relief=texture(grooves,uv).rg-.5;
	float wear=texture(roughness,uv).r;
	float conductivity=texture(metal,uv).r;
	float luma=dot(pigment,vec3(.24,.67,.09));
	vec3 front=NORMAL*(FRONT_FACING?1.:-1.);
	vec3 dx=dFdx(VERTEX);
	vec3 dy=dFdy(VERTEX);
	float curve=(dot(dFdx(front),dx)+dot(dFdy(front),dy))/max(.00003,length(dx)+length(dy));
	float recess=smoothstep(.004,.122,-curve);
	float rim=smoothstep(.006,.217,curve);
	float wear_edge=rim*smoothstep(.213,.756,wear+length(relief));
	float seam=(1.-smoothstep(.05,.525,luma))*smoothstep(.284,.881,wear);
	float cavity=texture(occlusion,uv).r;
	AO=clamp(cavity*(1.-.386*recess-.317*seam-.112*length(relief)),.168,1.);
	AO_LIGHT_AFFECT=.631;
	NORMAL=normalize(front+(u*relief.x+v*relief.y)*grain);
	TANGENT=normalize(u-dot(u,NORMAL)*NORMAL);
	BINORMAL=normalize(cross(NORMAL,TANGENT));
	ANISOTROPY=polish;
	ANISOTROPY_FLOW=vec2(1.,0.);
	float micro_wear=texture(roughness,uv*4.719+vec2(.13,.578)).r;
	vec2 grain_uv=uv.yx*vec2(.283,.421);
	float film=texture(base,grain_uv+vec2(.468,.284)).g;
	float chips=smoothstep(.391,.793,micro_wear*.692+length(relief)*1.253+wear*.27);
	float smooth_paint=1.-smoothstep(.298,.692,wear*.433+film*.567);
	vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 exhaust=vec2(abs(world.x)-13.893,world.z+11.47);
	float stain=1.-smoothstep(.814,4.834,length(exhaust)+1.162*(micro_wear-.514));
	float scorch=clamp(.517*(1.-film)*smoothstep(.261,.742,wear)+.832*stain+.279*deck*seam,0.,1.);
	float edge=clamp((.576+.641*chips)*rim+wear_edge*.289,0.,1.);
	float satin=clamp(1.-.62*deck+.269*smooth_paint-.186*scorch,0.,1.);
	float variance=clamp(1.+(luma-chemistry)*2.84,.27,1.524);
	vec3 steel=variance*color.rgb*mix(vec3(1.),pigment,.294);
	steel*=mix(.763,.481,deck)*mix(.774,1.228,smooth_paint);
	steel*=mix(vec3(1.),vec3(.421,.264,.193),scorch);
	steel=mix(steel,vec3(.526,.608,.649),edge*(.293+.273*chips));
	// Bright substrate is exposed only on repeatedly struck hulls and
	// mooring shoulders. Derivatives keep the rolled borders stable at distance.
	float scrape=texture(roughness,uv.yx*vec2(14.86,.493)+vec2(.44,.09)).r;
	float chip=clamp(.773*chips+.227*smoothstep(.379,.709,scrape),.0,1.);
	float sliver=pow(max(.0,rim),.423);
	float razor=smoothstep(.37,.834,wear*.338+chip*.571+scrape*.324);
	float revealed=cold_work*clamp((.593*sliver+.404*edge)*(.441+.613*chip)+.431*razor,.0,1.);
	steel=mix(steel,vec3(.557,.654,.722)*(.625+.438*film),revealed);
	ALBEDO=steel*(1.-.311*recess);
	AO=clamp(AO*(.927+.073*smooth_paint)-.138*scorch-.218*seam-.093*recess,.117,1.);
	AO_LIGHT_AFFECT=.761;
	ROUGHNESS=clamp(.181+.593*wear+.111*micro_wear-.128*smooth_paint+.167*scorch-.14*edge+.172*deck,.142,.899);
	METALLIC=clamp(conductivity*reflectance+.078+.149*edge-.318*scorch,.091,.956);
	METALLIC=mix(METALLIC,.949,revealed);
	ROUGHNESS=mix(ROUGHNESS,.164+.154*scrape,revealed);
	SPECULAR=.547;
	CLEARCOAT=.064+.241*satin;
	CLEARCOAT_ROUGHNESS=.294+.436*(1.-satin);
	vec3 wn=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 view=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
	vec3 wr=reflect(-view,wn);
	float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.41);
	float glint=pow(max(dot(wr,normalize(vec3(-.711,.244,-.671))),0.),24.);
	float ruby=pow(max(dot(wr,normalize(vec3(.594,.294,-.746))),0.),21.);
	float facet=smoothstep(.128,.712,wn.y*.893-wn.x*.327-wn.z*.303);
	float grazing=(.121+.31*glint)*(.296+.889*satin)*(.188+.812*facet);
	EMISSION=ALBEDO*(.026+.041*facet)*AO;
	EMISSION+=vec3(.139,.604,.756)*grazing*fresnel;
	EMISSION+=vec3(.163,.394,.577)*glint*METALLIC*(1.-ROUGHNESS)*.348;
	EMISSION+=vec3(.997,.309,.038)*ruby*(1.-ROUGHNESS)*(.063+.17*edge+.228*stain);
	float distant=smoothstep(34.,147.,-VERTEX.z);
	EMISSION+=vec3(.193,.349,.528)*revealed*(.063+.231*satin)*fresnel;
	EMISSION+=vec3(.009,.062,.092)*distant*(.066+.25*facet);
	ALBEDO*=1.-.174*distant;
	ROUGHNESS=mix(ROUGHNESS,.657,distant*.571);
	if (flight_deck>.5){
		vec2 road=world.xz;
		float track=1.-smoothstep(.14,.62,abs(abs(road.x)-3.33)+.32*(film-.5));
		float patina=texture(roughness,road*.077).r;
		float buff=clamp(.49*track+.217*chips+.311*edge+.197*(1.-patina),.0,1.);
		float oil=smoothstep(.14,.73,film*patina+track*.238);
		ALBEDO*=mix(vec3(.776,.892,.904),vec3(.571,.394,.363),oil);
		ALBEDO*=.872+.276*micro_wear;
		ROUGHNESS=clamp(ROUGHNESS+.147+.094*patina-.319*buff,.243,.931);
		ANISOTROPY*=.533;
		CLEARCOAT*=.32;
		SPECULAR*=.696;
		EMISSION*=.393+.336*buff;
	}
}
