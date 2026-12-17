extends RefCounted
## A time window of the actual animated socket; do not replay a static
## screen-space slash. Sleep with an empty buffer between performances.
const SPAN:=.118
const FILM=preload("res://episodes/orbit/prism_sweep.gdshader")
var samples:Array[Transform3D]=[]
var ages:=PackedFloat32Array()
var strip:ImmediateMesh
var node:MeshInstance3D
var fabric:ShaderMaterial
var ink:=.0
var strokes:=0
var flight:=0.

func bind(stage):
	node=MeshInstance3D.new()
	node.name="Afterlight"
	strip=ImmediateMesh.new()
	fabric=ShaderMaterial.new()
	fabric.shader=FILM
	node.mesh=strip
	node.material_override=fabric
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	stage.add_child(node)
	node.top_level=true
	node.global_transform=Transform3D.IDENTITY
	node.hide()

func warm(cam:Camera3D):
	# Compile the actual trail pipeline underneath the chapter transition,
	# using vertex alpha zero so late joins cannot leave a visible mark.
	var frame:=cam.global_transform
	var origin:=frame.origin-frame.basis.z*1.3-frame.basis.y*.78
	strip.clear_surfaces()
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	ink=.0
	_emit(Transform3D(frame.basis,origin),.0)
	_emit(Transform3D(frame.basis,origin+frame.basis.x*.25),SPAN*.27)
	strip.surface_end()
	node.show()
	node.set_meta("prepared",Engine.get_process_frames()+3)

func clear():
	ages.clear()
	samples.clear()
	if is_instance_valid(node) and node.visible:
		strip.clear_surfaces()
		node.hide()
	ink=.0

func start():
	clear()
	strokes+=1

func _emit(edge:Transform3D,age:float):
	var p:=edge.origin
	var ray:=edge.basis.y
	var v:=clampf(age/SPAN,.0,1.)
	var tint:=Color(1.,1.,1.,ink)
	for k in 2:
		strip.surface_set_color(tint)
		strip.surface_set_uv(Vector2(v,k))
		strip.surface_add_vertex(p+ray*(.224 if k==0 else 1.535))

func step(stage,dt:float,contact:float,ratio:float):
	if not is_instance_valid(node):return
	if ratio==1. and Engine.get_process_frames()<int(node.get_meta("prepared",0)):return
	if not stage.plate.is_visible_in_tree() or dt>.114:
		clear()
		return
	if dt<=.00001:return
	for i in ages.size():ages[i]+=dt
	while not ages.is_empty() and ages[-1]>SPAN:
		ages.remove_at(ages.size()-1)
		samples.pop_back()
	var drawing:=ratio>=.09 and ratio<.90
	if drawing:
		var current:Transform3D=stage.plate.global_transform.orthonormalized()
		if not samples.is_empty():
			var prev:Transform3D=samples.front()
			if prev.origin.distance_squared_to(current.origin)>.75:
				clear()
			else:
				var arc:float=(prev.basis.y-current.basis.y).length()
				flight=maxf(arc,flight)
				var mid:=clampi(ceili(arc*10.),1,10)
				for j in range(1,mid):
					var s:=float(j)/mid
					samples.push_front(prev.interpolate_with(current,s))
					ages.insert(0,dt*(1.-s))
		samples.push_front(current)
		ages.insert(0,0.)
		ink=smoothstep(.09,contact,ratio)*(1.-smoothstep(contact+.101,.91,ratio))
		ink*=.54 if stage.steady else .94
	else:
		ink=move_toward(ink,0.,dt*9.5)
	if samples.size()<2 or ink<.016:
		if node.visible:node.hide()
		return
	strip.clear_surfaces()
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in samples.size():_emit(samples[i],ages[i])
	strip.surface_end()
	node.show()
