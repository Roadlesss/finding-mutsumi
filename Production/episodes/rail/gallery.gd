extends RefCounted
# Stable IDs and authored dimensions. Neither random generated graphics nor
# fallback lettering can replace a missing signed print.
const ROOT="res://episodes/rail/art/"
const PRINT=preload("res://episodes/rail/rag.gdshader")
const PANE=preload("res://episodes/rail/pane.gdshader")
static var scans:={}
static var pane:ShaderMaterial

static func print_texture(id:String)->Texture2D:
	if scans.has(id):return scans[id]
	for ext in ["png","jpg","webp"]:
		var path:String=ROOT+id+"."+ext
		if not FileAccess.file_exists(path):continue
		scans[id]=preload("res://set/reel_stock.gd").texture(path)
		return scans[id]
	scans[id]=null
	return null

static func frame(craft,parent:Node3D,pose:Transform3D,car:int,side:int):
	var n:=car+1
	var is_b:=side>0
	var id:="rail_poster_%02d"%n
	var print_map:Texture2D
	if is_b:
		print_map=print_texture(id+"b")
		if not print_map:print_map=print_texture("rail_poster_%02d"%(n%3+1))
	if not print_map:print_map=print_texture(id)
	if not print_map:return
	var obj:Node3D=craft.group(parent)
	obj.transform=pose
	craft.EXPRESS.dress(craft,obj,"Gallery",[Transform3D.IDENTITY],car)
	var paper:=ShaderMaterial.new()
	paper.shader=PRINT
	paper.set_shader_parameter("pigment",print_map)
	paper.set_shader_parameter("fibres",craft.Fabric.load_map("nap","tone"))
	paper.set_shader_parameter("hessian",craft.Fabric.load_map("nap","normal"))
	if not pane:
		pane=ShaderMaterial.new()
		pane.shader=PANE
	for face in [paper,pane]:
		var m:=QuadMesh.new()
		m.size=Vector2(.751,1.1265)
		var panel:=MeshInstance3D.new()
		obj.add_child(panel)
		panel.mesh=m
		panel.cast_shadow=0
		panel.position.z=.0658 if face==paper else .0698
		panel.material_override=face

