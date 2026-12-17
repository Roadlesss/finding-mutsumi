shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform float travelled;
uniform float clock;
uniform float latch;

void fragment(){
    // UV.x on the inlaid braid is in metres, including the two open bays.
    float u = UV.x;
    float lip = min(min(abs(u-5.42),abs(u-6.96)), min(abs(u-19.73),abs(u-21.61)));
    float edge = 1.0-smoothstep(0.03,1.12,lip);
    float wake = 1.0-smoothstep(0.35,2.8,abs(u-travelled));
    float tail = fract((u-clock*4.5)/4.7);
    float wave = smoothstep(.69,.995,tail)*(1.0-smoothstep(.984,1.0,tail));
    vec3 hue = mix(vec3(.032,.54,.79),vec3(.48,.34,.89),smoothstep(9.0,26.0,u));
    hue = mix(hue,vec3(.98,.34,.054),edge);
    hue = mix(hue,mix(vec3(.88,.112,.06),vec3(.08,.88,.56),latch),smoothstep(36.,38.,u));
    ALBEDO = hue*.55;
    ROUGHNESS = .21;
    EMISSION = hue*(.72+.9*wake+1.4*wave+edge*(.65+.26*cos(clock*4.2)));
}
