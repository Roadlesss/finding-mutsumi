shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D sheet_tone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sheet_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 color:source_color;
uniform bool joints=false;
varying vec3 p;
varying vec3 axis;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    axis=abs(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 n=normalize(NORMAL);
    vec2 q=axis.x>max(axis.y,axis.z)?p.zy:(axis.y>axis.z?p.xz:p.xy);
    vec2 uv=q*.411;
    vec2 block=q*vec2(.78,1.93);
    block.x+=mod(floor(block.y),2.)*.42;
    vec2 local=fract(block);
    vec2 gap=min(local,1.-local)*vec2(1.28,.51);
    float course=smoothstep(.0018,.022,min(gap.x,gap.y));
    float rim=0.;
    if(joints){
        vec2 j=floor(block);
        uv+=fract(j.yx*vec2(.483,.35));
        rim=smoothstep(.009,.02,min(gap.x,gap.y))-smoothstep(.02,.058,min(gap.x,gap.y));
    }else{
        course=1.;
    }
    float lightness=dot(texture(sheet_tone,uv).rgb,vec3(.29,.53,.18));
    float veins=dot(texture(sheet_tone,uv*.58+q*.017).rgb,vec3(.29,.53,.18));
    float erosion=texture(sheet_rough,uv*3.21).r;
    vec2 norm=texture(sheet_normal,uv*2.21).xy*2.-1.;
    vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
    vec2 du=dFdx(q),dv=dFdy(q);
    vec3 a=cross(dy,n),b=cross(n,dx);
    vec3 t=a*du.x+b*dv.x;
    vec3 bi=a*du.y+b*dv.y;
    vec3 bump=(t*norm.x+bi*norm.y)*inversesqrt(max(1e-12,max(dot(t,t),dot(bi,bi))));
    NORMAL=normalize(n+bump*.64);
    vec3 rock=color.rgb*(.4+.65*lightness+.43*veins+.17*erosion);
    ALBEDO=rock*(.37+course*.63+rim*.29);
    ROUGHNESS=clamp(.28+erosion*.47-.165*rim,.23,.92);
    SPECULAR=.37;
    AO=(.49+.51*course)*(.61+.39*smoothstep(-.1,.69,p.y))*(.8+.2*veins);
}
