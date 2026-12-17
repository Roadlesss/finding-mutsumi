extends RefCounted
# Mutopia-2008/04/16-1379. Nine different A4 leaves from KV 309.
const STOCK=preload("res://prologue/campus/pigment.gd")
static var plates:={}
static var mounts:={}
static func _sheet(id:int,blackboard:bool)->ShaderMaterial:
	var key=id+(10 if blackboard else 0)
	if plates.has(key):return plates[key]
	var sheet=ShaderMaterial.new()
	sheet.shader=preload("res://prologue/campus/scores/ink.gdshader")
	var path="res://prologue/campus/scores/kv309-%02d.png"%id
	sheet.set_shader_parameter("score",preload("res://set/reel_stock.gd").texture(path))
	var texture="worn_cracked_plaster" if blackboard else "painted_plaster_wall"
	for pair in [["fibers","tone"],["tooth","normal"],["rough","rough"]]:
		sheet.set_shader_parameter(pair[0],STOCK._surface_map(texture,pair[1]))
	sheet.set_shader_parameter("offset",Vector2(.04*id,.176*id))
	sheet.set_shader_parameter("chalk",blackboard)
	sheet.set_shader_parameter("curl",.0 if blackboard else .021+sin(id*.96)*.008)
	plates[key]=sheet
	return sheet

static func put(parent:Node3D,index:int,pos:=Vector3.ZERO,width:=.259,height:=.365,blackboard:=false)->MeshInstance3D:
	var quad=MeshInstance3D.new()
	var size=Vector2(width,height)
	if not mounts.has(size):
		var surface=QuadMesh.new()
		surface.size=size
		surface.subdivide_width=16
		surface.subdivide_depth=10
		mounts[size]=surface
	quad.mesh=mounts[size]
	quad.name="Mozart%02d"%index
	parent.add_child(quad)
	quad.position=pos
	quad.material_override=_sheet(1+posmod(index-1,9),blackboard)
	return quad
