extends RefCounted
# Independent PBR library for the spring school set. Source photographs reside
# beside the shader so packaged builds use the same source files as the editor.
const STOCK={
	"terrazzo":["terrazzo_tiles",2.461,"eadbbf",.236,.362,.467,0],
	"strips":["wood_floor_worn",2.716,"dfbd91",.174,.33,.521,1],
	"wall":["painted_plaster_wall",2.848,"d8dfd9",.407,.452,.826,2],
	"peel":["worn_plaster_wall",3.268,"50847a",.136,.768,.564,3],
	"ruin":["damaged_plaster",3.977,"617d77",.244,.673,.613,3],
	"slate":["worn_cracked_plaster",2.991,"244842",.171,.219,.767,4],
	"tiles":["dirty_tiles",2.657,"45696b",.026,.416,.472,5],
	"maple":["oak_wood_planks",1.228,"c69562",.291,.297,.441,6]
}
static var atlas:={}
static var finishes:={}
static func _surface_map(id:String,kind:String):
	var path="res://prologue/campus/"+id+"_"+kind+".jpg"
	if not atlas.has(path):
		atlas[path]=preload("res://set/reel_stock.gd").texture(path,kind=="normal")
	return atlas[path]

static func varnish(id:String,tone:="")->ShaderMaterial:
	var label=id+"#"+tone
	if finishes.has(label):return finishes[label]
	var row=STOCK[id]
	var material=ShaderMaterial.new()
	material.shader=preload("res://prologue/campus/glaze.gdshader")
	for channel in ["tone","normal","rough"]:
		material.set_shader_parameter("sheet_"+channel,_surface_map(row[0],channel))
	material.set_shader_parameter("wash",Color(row[2] if tone=="" else tone))
	material.set_shader_parameter("span",row[1])
	material.set_shader_parameter("luma",row[3])
	material.set_shader_parameter("emboss",row[4])
	material.set_shader_parameter("roughness",row[5])
	material.set_shader_parameter("kind",row[6])
	finishes[label]=material
	return material

static func fit(node:MeshInstance3D,day:String,night:="",tone:=""):
	node.material_override=varnish(day,tone)
	if not night.is_empty():
		node.add_to_group("campus_walls")
		if node.get_child_count()==0:node.add_child(Marker3D.new())
		node.set_meta("late",night)
	return node

static func darken(root:Node):
	for item in root.get_tree().get_nodes_in_group("campus_walls"):
		if is_instance_valid(item) and root.is_ancestor_of(item):
			item.material_override=varnish(item.get_meta("late"))


static func pressed(mesh:Mesh,kind:int,value:Color)->ShaderMaterial:
	var bounds=mesh.get_aabb()
	var label="pressed"+str(kind)+value.to_html()+str(bounds)
	if finishes.has(label):return finishes[label]
	var material=ShaderMaterial.new()
	material.shader=preload("res://prologue/campus/pressed.gdshader")
	material.set_shader_parameter("half_span",bounds.size*.5)
	material.set_shader_parameter("pivot",bounds.get_center())
	material.set_shader_parameter("pigment",value)
	material.set_shader_parameter("finish",kind)
	for pair in [["groove","normal"],["polish","rough"],["base_map","tone"],["cavities","occlusion"]]:
		material.set_shader_parameter(pair[0],_surface_map("blue_metal_plate",pair[1]))
	finishes[label]=material
	return material
