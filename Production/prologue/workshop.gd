extends RefCounted
## Shared, authored props for the two adjacent thresholds. The meshes only
## indicate the existing hazards and never create extra collision.
const PATH:="res://set/intermission.case"
const SURFACE=preload("res://prologue/prefect.gdshader")
static var meshes:={}
static func take(id:String)->MeshInstance3D:
	if meshes.is_empty():
		var root:=preload("res://set/reel_stock.gd").model(PATH)
		if not root:return null
		var palette:={}
		for part in root.find_children("*","MeshInstance3D",true,false):
			var m:Mesh=part.mesh
			meshes[String(part.name).trim_prefix("Art_")]=m
			for j in m.get_surface_count():
				var base:=m.surface_get_material(j) as StandardMaterial3D
				var tag:=base.resource_name
				if not palette.has(tag):
					var mat:=ShaderMaterial.new()
					mat.shader=SURFACE
					mat.set_shader_parameter("color",base.albedo_color)
					mat.set_shader_parameter("stock",1 if tag in ["Foil","Brass"] else (3 if tag=="Beacon" else 0))
					palette[tag]=mat
				m.surface_set_material(j,palette[tag])
		root.free()
	var unit:=MeshInstance3D.new()
	unit.name=id
	unit.mesh=meshes[id]
	unit.scale=Vector3.ONE*.001
	return unit
