extends RefCounted
# The row is read from the player's left (+Z) to right (-Z).
# A cast porcelain shell, gilt lip and water meniscus are distinct
# surfaces. Only the glazing, water level and size vary between voices.
const NOTES:=7
const TOP:=.669+.117*.5
const FILL:=[.065,.0595,.054,.0485,.043,.0375,.032]
const GLAZE:=["bd4241","da7953","dab85b","28786b","528bab","536698","9572a5"]
const KEYS:=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7]
const PAD:=[KEY_KP_1,KEY_KP_2,KEY_KP_3,KEY_KP_4,KEY_KP_5,KEY_KP_6,KEY_KP_7]

static func radius(index:int)->float:
	return .054+(.009/.011)*(float(FILL[index])-.032)

static func build(stage,parent:Node3D,pegs:Array):
	for j in NOTES:
		var offset:=float(j-3)
		var at:=Vector3(.79-.0118*offset*offset,TOP,-.192*offset)
		var bowl:Node3D=stage.model("Porcelain3",parent,at)
		bowl.name="Porcelain"+str(j)
		var scale_factor:=1.025-.009*j
		bowl.scale=Vector3.ONE*scale_factor
		pegs.append(bowl)
		for part in bowl.find_children("*","MeshInstance3D",true,false):
			_fill(part,stage.finish(GLAZE[j],.0,.826),j)
		stage.pool(parent,at+Vector3.UP*.0008,Vector2(.121,.118)*scale_factor,.324)
		# Inlaid brass dots make the keyboard order legible from either end.
		for n in j+1:
			var centre:=Vector3(1.048,TOP+.0004,at.z+.014*(n-j*.5))
			stage.ball(parent,centre,Vector3(.0046,.0009,.0046),"metal/f8d697")

static func _fill(part:MeshInstance3D,glaze:Material,index:int):
	var raw:=part.mesh
	var copy:=ArrayMesh.new()
	for k in raw.get_surface_count():
		var arrays:=raw.surface_get_arrays(k)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var coat:=raw.surface_get_material(k)
		var low:=INF
		var high:=-INF
		for p in points:
			low=minf(low,p.y)
			high=maxf(high,p.y)
		if low<.003 and high>.08:
			coat=glaze
		elif low>.062 and high<.07:
			# Original 65 mm fill, including the reflected white ring.
			var ratio:=radius(index)/.081
			for k2 in points.size():
				var at:=points[k2]
				points[k2]=Vector3(at.x*ratio,at.y+float(FILL[index])-.065,at.z*ratio)
			arrays[Mesh.ARRAY_VERTEX]=points
		copy.add_surface_from_arrays(raw.surface_get_primitive_type(k),arrays)
		copy.surface_set_material(k,coat)
	part.mesh=copy

static func note(event:InputEventKey,bindings:Dictionary)->int:
	if not event.pressed or event.echo or event.alt_pressed or event.ctrl_pressed or event.meta_pressed:return -1
	var code:=int(event.physical_keycode if event.physical_keycode else event.keycode)
	# A remapped gameplay key always wins. Both digit rows and pointing
	# at any bowl remain separate ways to play without entering a mode.
	if code in bindings.values():return -1
	var main:=KEYS.find(code)
	return main if main>=0 else PAD.find(code)
