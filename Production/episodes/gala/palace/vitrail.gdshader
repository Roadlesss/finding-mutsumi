shader_type spatial;
render_mode cull_disabled,unshaded;
uniform sampler2D window:source_color,filter_linear_mipmap,repeat_disable;
uniform float luminance=1.;
void fragment(){
    vec3 stained=texture(window,UV).rgb;
    float b=max(stained.r,max(stained.g,stained.b));
    float l=pow(b,1.216);
    vec3 lead=vec3(.003,.002,.004);
    vec3 color=stained * vec3(1.09,.95,1.25);
    ALBEDO=lead+color*(3.7+.91*l)*luminance;
}