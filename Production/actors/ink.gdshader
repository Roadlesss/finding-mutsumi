shader_type spatial;
stencil_mode write, compare_always, 7;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec3 ink : source_color = vec3(.24,.18,.27);
uniform float stroke = .00047;
void vertex(){
	VERTEX+=NORMAL*stroke;
}
void fragment(){
	ALBEDO=ink;
}
