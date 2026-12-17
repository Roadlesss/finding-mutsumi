shader_type spatial;
render_mode unshaded,cull_back;
uniform sampler2D silver : source_color,filter_linear,repeat_disable;
void fragment(){
    vec2 uv = vec2(1.0 - UV.x, UV.y);
    vec3 c = texture(silver,uv).rgb;
    float d = UV.x + UV.y * .42;
    float shine = step(.29,d)*step(d,.345)+step(.36,d)*step(d,.375)+step(1.08,d)*step(d,1.14);
    vec2 sides = abs(UV-.5);
    float rim = smoothstep(.458,.50,max(sides.x,sides.y));
    ALBEDO = c*vec3(.86,.891,.91) + vec3(.009,.016,.023)*(.6+shine*.58+rim*1.6);
}
