shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D sheet_tone : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_rough : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D obsidian_tone : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D obsidian_rough : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D obsidian_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;

// The paving is split by stepped joints. Course offsets and quartz cuts live
// in world space, so they stay attached to the masonry in the upper galleries.
varying vec3 p;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float slab(vec2 q) {return fract(43.53*fract(dot(q,vec2(.2271,.6173))));}
void fragment(){
    vec2 grid=p.xz*vec2(.605,1.046);
    grid.x+=mod(floor(grid.y),2.)*.49;
    vec2 id=floor(grid);
    float seed=slab(id);
    vec2 uv=p.xz*.304+id*.0157;
    vec2 st=p.xz*.612+vec2(.151,.371);
    vec3 pale=texture(sheet_tone,uv).rgb;
    vec3 blue=texture(obsidian_tone,st).rgb;
    vec2 n=texture(sheet_normal,uv).rg*2.-1.;
    vec2 dent=texture(obsidian_normal,st).rg*2.-1.;
    float pits=texture(sheet_rough,uv*1.7).r;
    float grain=texture(obsidian_rough,st).r;
    vec2 edge=fract(grid)-.5;
    vec2 gap=(.5-abs(edge))*vec2(1.653,.956);
    float pitch=dot(pale,vec3(.23,.64,.13));
    float d=min(gap.x,gap.y)+.012*(pits-.5)+.019*(grain-.52)+.009*dent.r;
    float coarse=fwidth(d)*.5;
    float bed=smoothstep(.007-coarse,.015+coarse,d);
    float dip=smoothstep(.007,.063+coarse,d);
    vec3 stone=vec3(.114,.146,.167)*(.68+.42*seed+.32*pitch)+blue*vec3(.442,.383,.36);
    stone*=.789+.24*grain+.21*pits;
    float broken=smoothstep(.26,.59,grain+pits*.18);
    float bevel=bed*(1.-dip);
    vec2 chisel=(gap.x<gap.y?vec2(1.,0.):vec2(0.,1.))*sign(edge);
    vec2 bump=.27*n+.58*dent+chisel*(bevel*.58);
    stone=stone*(.64+.36*dip)+vec3(.072,.076,.053)*bevel*broken;
    // Etched copper compass line, only in the centre of the floor.
    float radius=length(vec2(p.x,p.z+110.31));
    float line=abs(abs(radius-9.761)-.076);
    float vein=bed*(.25+.71*broken)*(1.-smoothstep(.008,.024+fwidth(radius),line));
    ALBEDO=mix(vec3(.009,.008,.012),mix(stone,vec3(.265,.137,.061),vein),bed);
    AO=.302+.698*dip;
    AO_LIGHT_AFFECT=.752;
    NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(bump.x,0.,bump.y));
    METALLIC=.027+.51*vein;
    ROUGHNESS=clamp(.62+grain*.18+pits*.134-.289*vein,.43,.986);
    SPECULAR=.203+.167*vein;
}
