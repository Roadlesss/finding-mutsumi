extends RefCounted
# Silverleaf.glb is a Blender library of reusable carriage assemblies.
# Import once, retain only ArrayMeshes. No Blender scene nodes remain live.
const LIBRARY="res://episodes/rail/express.cast"
const SERVICE="res://episodes/rail/silver.cast"
const GLAZE=preload("res://episodes/rail/enamel.gdshader")
const FINISH={
	"walnut":"572e24", "mahogany":"8c5435", "inlay":"995f51",
	"lacquer":"452420", "ebony":"402122", "parquet":"875150",
	"brass":"e8aa57", "gilt":"f6cc83", "bronze":"b57648",
	"cherry":"773646","wine":"65162b","ruby":"ab4853",
	"moss":"12593f","pine":"164636","thread":"58a38b",
	"copper":"ba7733","plum":"803143","wool":"702336",
	"amber":"ffca82","opal":"ffe6b2","ivory":"ffefd1",
	"ink":"172136","glass":"286f68","teal":"317970","cream":"efddbe"
}
static var pieces:={}
static var finishes:={}
const CITY=preload("res://episodes/rail/facade.gdshader")
const URBAN=["masonry","slate","quartz","beacon"]
static func stone(kind:String)->Material:
	if finishes.has(kind):return finishes[kind]
	var paint:=ShaderMaterial.new()
	paint.shader=CITY
	paint.set_shader_parameter("finish",URBAN.find(kind))
	finishes[kind]=paint
	return paint
static var service_palette:={}
static func enamel(craft,kind:String,color:String,power:float)->Material:
	var id:=kind+color
	if finishes.has(id):return finishes[id]
	var src:StandardMaterial3D=service_palette[kind]
	var finish:=ShaderMaterial.new()
	finish.shader=GLAZE
	finish.set_shader_parameter("glaze",Color(color))
	finish.set_shader_parameter("chrome",src.metallic)
	finish.set_shader_parameter("dull",src.roughness)
	finish.set_shader_parameter("glow",power)
	var stock:="silver"
	var power_scale:=.358
	var pitch:=.356
	var surface_type:=1
	if kind in ["leather","hide","stitch","rubber"]:
		stock="leather"
		power_scale=1.52
		pitch=.286
		surface_type=2
	elif kind in ["espresso","marmalade","custard","caramel","berry","sprig","sugar","bread","raspberry","matcha","biscuit","chocolate"]:
		stock="pastry"
		power_scale=.962 if kind in ["sugar","bread","biscuit"] else .317
		pitch=.106
		surface_type=3
	elif kind in ["porcelain","pearl","wineglass","crystal","ice","redled","rubyglass","sapphire","emerald","shade","tourmaline"]:
		power_scale=.129
		pitch=.107
		surface_type=0
	elif kind in ["jet","alloy","boss","mesh","buckle","gunmetal","coil"]:
		stock="brass"
		power_scale=1.27
		pitch=.489
	finish.set_shader_parameter("tone",craft.Fabric.load_map(stock,"tone"))
	finish.set_shader_parameter("scratches",craft.Fabric.load_map(stock,"rough"))
	finish.set_shader_parameter("relief",craft.Fabric.load_map(stock,"normal"))
	finish.set_shader_parameter("specimen",surface_type)
	finish.set_shader_parameter("depth",power_scale)
	finish.set_shader_parameter("pitch",pitch)
	if surface_type==1:finish.set_shader_parameter("metal_scan",craft.Fabric.load_map(stock,"metal"))

	finishes[id]=finish
	return finish

# Three-dimensional equipment uses the same scans as the carriage. The
# flat card photographs and their authored lighting keep the original finish.
static func dress_prop(craft,prop:Node3D,instrument:=false):
	prepare()
	for piece in prop.find_children("*","GeometryInstance3D",true,false):
		var cover:Material=piece.material_override
		if not cover is StandardMaterial3D:continue
		var surface:=cover as StandardMaterial3D
		if surface.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or surface.emission_enabled:continue
		var color:=surface.albedo_color.to_html(false)
		var coating:Material
		if color in ["161627","50251f","512032","8a1730","155650"]:
			coating=enamel(craft,"leather",color,0.)
		elif color in ["211521","8c5435","72342f"]:
			coating=craft.Fabric.dye("wall",color)
		elif color in ["e8aa57","b57648","f7c15f","f8d6a1"]:
			coating=craft.Fabric.dye("brass",color)
		elif color in ["ffefd1","feddd5"]:
			coating=enamel(craft,"porcelain",color,0.)
		elif color in ["18385a","172136","232031","504451","1c131a"]:
			coating=enamel(craft,"gunmetal",color,0.)
		else:
			coating=enamel(craft,"enamel",color,0.)
		piece.material_override=coating
	if instrument:
		# The carved green body was previously classified as green upholstery.
		for piece in prop.find_children("*","MeshInstance3D",true,false):
			var skin:Material=piece.material_override
			if skin==craft.Fabric.dye("nap","164636"):
				piece.material_override=enamel(craft,"enamel","164636",0.)

static func prepare():
	if not pieces.is_empty():return
	for path in [LIBRARY,SERVICE]:_append(path)

static func _append(path:String):
	var library:=preload("res://set/reel_stock.gd").model(path)
	if not library:return
	for section in library.find_children("*","MeshInstance3D",true,false):
		var title:=String(section.name)
		var group:=title.get_slice("__",0)
		var coating:=title.get_slice("__",1)
		if not FINISH.has(coating):
			var src=section.mesh.surface_get_material(0)
			if src is StandardMaterial3D:service_palette[coating]=src
			else:
				push_error(title)
				continue
		if not pieces.has(group):pieces[group]=[]
		pieces[group].append([section.mesh,coating])
	library.free()

static func dress(craft,parent:Node3D,assembly:String,frames:Array,zone:int):
	prepare()
	if not pieces.has(assembly):
		push_error(assembly)
		return
	for part in pieces[assembly]:
		var kind:String=part[1]
		var color:String=FINISH.get(kind,"")
		if color.is_empty():color=service_palette[kind].albedo_color.to_html(false)
		if kind=="enamel":color=["155347","872930","175074","700d22"][zone]
		if kind=="ice":color="ff642c" if zone==3 else "6dffed"
		if kind=="tourmaline":color="ce3c36" if zone==3 else "24767d"
		if kind=="hide":color=["711c31","174b4c","81412e","452420"][zone]
		if kind=="wool":color=["702336","163f37","65162b","381023"][zone]
		if kind=="wine":color=["65162b","773646","6c1629","511026"][zone]
		if kind=="plum":color=["803143","12593f","773646","591735"][zone]
		var power:=.0
		if kind=="amber":power=2.25
		if kind=="opal":power=1.49
		if kind=="glass":power=.36
		if kind=="ice":power=2.66
		if kind=="redled":power=1.62
		if kind=="shade":power=2.37
		if kind=="crystal":power=.481
		if kind=="tourmaline":power=.67
		var coat:Material
		if kind in URBAN:
			power=.1
			coat=stone(kind)
		elif service_palette.has(kind):coat=enamel(craft,kind,color,power)
		elif kind in ["walnut","mahogany","lacquer","ebony"]:coat=craft.Fabric.dye("wall",color)
		elif kind in ["brass","bronze","gilt","copper"]:coat=craft.Fabric.dye("brass",color)
		else:coat=craft.mat(color,power)
		if assembly=="Floor" and kind in ["mahogany","parquet"]:coat=craft.Fabric.dye("board",color)
		if assembly=="Floor" and kind=="wool":coat=craft.Fabric.dye("brocade",["841329","730c26","74122c","670e23"][zone])
		if assembly=="Berth" and kind in ["moss","pine"]:coat=craft.Fabric.dye("nap","11533e" if kind=="moss" else "154332")
		if assembly in ["Crate","Bolster"] and kind=="plum":coat=craft.Fabric.dye("nap" if zone==1 else "velour",color)
		# Singletons get a tight frustum bound; repeating elements share one draw.
		if frames.size()==1:
			var model:=MeshInstance3D.new()
			model.mesh=part[0]
			model.material_override=coat
			parent.add_child(model)
			model.transform=frames[0]
			if power>.0:model.cast_shadow=0
		elif frames.size()>1:
			var copies:=MultiMesh.new()
			copies.transform_format=MultiMesh.TRANSFORM_3D
			copies.mesh=part[0]
			copies.instance_count=frames.size()
			for i in frames.size():copies.set_instance_transform(i,frames[i])
			var model:=MultiMeshInstance3D.new()
			model.multimesh=copies
			model.material_override=coat
			parent.add_child(model)
			if power>.0:model.cast_shadow=0

