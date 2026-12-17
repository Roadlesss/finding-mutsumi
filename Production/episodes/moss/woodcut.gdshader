shader_type canvas_item;
render_mode unshaded,blend_disabled;
// The practical lens already knows object distance. Never resample the stage
// or the people onto a coarser grid. Only the top and bottom of the frame
// soften as they recede from the focus plane; sprites retain their own texels.
uniform sampler2D cast_matte:hint_default_black,filter_linear,repeat_disable;
uniform sampler2D paper:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform vec3 stitch_u=vec3(0.);
uniform vec3 stitch_v=vec3(0.);
uniform bool stitched=false;
uniform sampler2D cloth:filter_nearest,repeat_disable,hint_default_black;
float value(vec3 c){return dot(c,vec3(.248,.653,.099));}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 in_focus=textureLod(paper,uv,0.).rgb;
	float tilt=smoothstep(.32,.565,abs(uv.y-.518+.037*(uv.x-.5)));
	float blur=clamp(.67+log2(max(1.,1./(900.*SCREEN_PIXEL_SIZE.y))),.38,1.5);
	vec3 scene=mix(in_focus,textureLod(paper,uv,blur).rgb,.69*tilt);
	float mid=value(scene);
	vec3 pigment=vec3(mid)+(scene-mid)*1.122;
	// Warm light and cool violet occlusion, without reducing the tonal range.
	float split=1.-smoothstep(.028,.38,mid);
	pigment=(pigment-.451)*1.064+.451;
	pigment=mix(pigment,vec3(.091,.057,.155)+pigment*.73,split*.49);
	pigment+=vec3(.019,.007,-.012)*smoothstep(.33,.82,mid);
	float sunny=smoothstep(.76,.946,textureLod(paper,uv,4.).r);
	pigment+=vec3(.037,.020,.006)*sunny*(1.-mid);
	pigment*=1.-tilt*.045;
	vec3 coords=vec3(uv,1.);
	vec2 silk=vec2(dot(coords,stitch_u),dot(coords,stitch_v));
	float cover=textureLod(cast_matte,uv,0.).r;
	if(stitched && min(silk.x,silk.y)>0. && max(silk.x,silk.y)<1.){
		cover=max(cover,textureLod(cloth,silk,0.).a);
	}
	COLOR=vec4(mix(clamp(pigment,vec3(0.),vec3(1.)),in_focus*vec3(1.026,1.005,.99),cover),1.);
}
