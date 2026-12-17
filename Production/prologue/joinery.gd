extends RefCounted
# Runtime models have a common millimetre-to-metre transform in the offline export.
# Keep independent mesh origins so that doors rotate on their hinges.
const SURF=preload("res://set/surface.gd")
const SCHOOL="res://prologue/School.case"
static var stock:={}
const STOCK=preload("res://prologue/campus/pigment.gd")
const KIND={"Ivory":5,"Enamel":0,"Gilt":1,"Teal":0,"Porcelain":5,"Lacquer":2,"Ebony":2,"Bronze":1,"Cream":5,"Shadow":4,"Rose":3,"Green":4,"Sage":0,"Bark":4,"BarkRidge":4}

static func _read(file:String):
	var scene:=preload("res://set/reel_stock.gd").model(file)
	if not scene:return
	for part:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		var key=String(part.name).trim_prefix("Art_")
		var shape:Mesh=part.mesh
		for i in shape.get_surface_count():
			var mat=shape.surface_get_material(i) as StandardMaterial3D
			if not mat:continue
			var cloth=mat.resource_name.get_slice("_",0)
			if (file==SCHOOL or file.ends_with("Wish.case")) and KIND.has(cloth):
				shape.surface_set_material(i,STOCK.pressed(shape,KIND[cloth],mat.albedo_color))
			elif (file==SCHOOL or file.ends_with("Wish.case")) and cloth=="metal":
				var kind=1 if mat.resource_name in ["metal_Ferrule","metal_Brass","metal_Honey"] else (0 if mat.resource_name in ["metal_Enamel","metal_Indigo"] else 6)
				shape.surface_set_material(i,STOCK.pressed(shape,kind,mat.albedo_color))
			elif cloth=="oak" and (file==SCHOOL or file.ends_with("Wish.case")):
				shape.surface_set_material(i,preload("res://prologue/campus/pigment.gd").varnish("maple",mat.albedo_color.to_html(false)))
			elif (file==SCHOOL or file.ends_with("Wish.case")) and cloth in ["metal","hide","linen","velvet"]:
				shape.surface_set_material(i,SURF.pigment(cloth,mat.albedo_color))
		stock[file+"#"+key]=shape
	scene.free()

static func put(parent:Node3D,id:String,pos:=Vector3.ZERO,yaw:=0.,file:=SCHOOL)->MeshInstance3D:
	var key=file+"#"+id
	if not stock.has(key):_read(file)
	var ob=MeshInstance3D.new()
	ob.mesh=stock[key]
	ob.name=id
	parent.add_child(ob)
	ob.position=pos
	ob.rotation.y=yaw
	return ob

static func solid(parent:Node3D,pos:Vector3,size:Vector3)->StaticBody3D:
	var block=StaticBody3D.new()
	var area=CollisionShape3D.new()
	var shape=BoxShape3D.new()
	shape.size=size
	area.shape=shape
	block.add_child(area)
	parent.add_child(block)
	block.position=pos
	return block
