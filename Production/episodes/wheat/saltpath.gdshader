shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;

// The streamed slabs recycle every 120 metres. Sample absolute distance
// travelled, so that even the little stones stay pinned on lane changes.
uniform sampler2D pigment:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rough:filter_linear_mipmap,repeat_enable;
uniform sampler2D brick:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D broken:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D chalk:filter_linear_mipmap,repeat_enable;
uniform sampler2D silt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grit:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D salt:filter_linear_mipmap,repeat_enable;
uniform float travel=0.;
varying vec3 path;
varying vec3 origin;
void vertex(){
	path=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	path.z-=travel;
	origin=VERTEX;
}
void fragment(){
	vec2 p=path.xz;
	vec2 bend=vec2(.121*sin(p.y*.291)+.043*sin(p.x*.411),.107*cos(p.x*.421+p.y*.2));
	vec2 coast=mat2(vec2(.848,.53),vec2(-.53,.848))*(p+bend);
	vec2 uv0=(p+bend*.41)*vec2(.327,.395)+vec2(.361,.773);
	vec2 uv1=coast*.47+vec2(.461,.276);
	vec2 uv2=coast*1.287+p*.159;
	vec3 tile=texture(pigment,uv0).rgb;
	vec3 course=texture(brick,uv1).rgb;
	vec3 stone=texture(silt,uv2).rgb;
	vec2 disp=texture(grit,coast*.107).rg-.5;
	float edge=abs(p.x)+1.6*disp.x+.33*sin(p.y*.68+.22*p.x);
	float shoulder=smoothstep(4.06,6.51,edge);
	float wash=texture(silt,coast*.122+disp*.056).g;
	float seams=1.-smoothstep(.046,.157,tile.g);
	float wind=sin(p.y*.451+p.x*.377)+.6*cos(p.x*1.16+p.y*.349);
	float erode=smoothstep(.45,.776,wash*2.11+.332*wind+.297*disp.y+.56*shoulder);
	float sand=clamp(shoulder*.691+seams*wash*2.41+smoothstep(.112,.283,wash)*.31+.066*wind,.0,.947);
	vec3 blocks=mix(tile,course,erode);
	vec3 sand_wash=vec3(.279,.177,.092)+stone*vec3(2.11,1.72,1.71);
	float seam_ao=1.-seams*.191*(1.-erode)*(1.-sand);
	float ridge=max(abs(origin.x)*.4386,abs(origin.z)*.5);
	float rim=smoothstep(.986,.998,ridge);
	float chip=texture(salt,uv2*.53).x;
	// Wear belongs to the slab, never to the projected silhouette.
	float sunbleach=rim*.148*chip+pow(max(.0,1.-chip),3.)*.28;
	vec3 warm=(blocks*vec3(1.572,1.34,1.02)+vec3(.061,.023,.008));
	vec3 shade=mix(warm,sand_wash,sand)*(1.+sunbleach-wash*.48);
	ALBEDO=shade*seam_ao*(1.-.233*shoulder);
	vec2 tile_n=texture(grain,uv0).xy*2.-1.;
	vec2 course_n=texture(broken,uv1).xy*2.-1.;
	vec2 stone_n=texture(grit,uv2).xy*2.-1.;
	mat2 back=mat2(vec2(.848,-.53),vec2(.53,.848));
	vec2 slope=mix(tile_n,back*course_n,erode);
	slope=slope*(.963-sand*.81)+(back*stone_n)*(.204+.541*sand);
	vec3 normal_xz=mat3(VIEW_MATRIX)*vec3(slope.x,.0,slope.y);
	NORMAL=normalize(NORMAL+normal_xz);
	float worn=mix(texture(rough,uv0).r,texture(chalk,uv1).r,erode);
	ROUGHNESS=clamp(mix(worn,texture(salt,uv2).r,sand)+.092*seams-.087*sunbleach,.42,.99);
	SPECULAR=.283;
	AO=seam_ao*(1.-.37*shoulder)*(1.-.16*rim);
	AO_LIGHT_AFFECT=.43;
}
