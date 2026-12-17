extends Node3D
# Coordinates are local to the dressing-room set. The blades pivot OUT, then
# lie along the corridor walls, beyond both the plaster and the reveal.
const STOCK=preload("res://set/reel_stock.gd")
const AXIS_X:=1.377
const AXIS_Z:=-6.226
const FACE_Z:=.071
const ARC:=PI*178./180.
static var stock:Dictionary={}
var hinges:Array[Node3D]=[]
var swept:=-1.

func build(cabinet)->void:
	if stock.is_empty():
		var piece:Node3D=STOCK.model("res://prologue/salon_pair.case")
		if not piece:return
		for node:MeshInstance3D in piece.find_children("*","MeshInstance3D",true,false):
			var model:Mesh=node.mesh
			for index in model.get_surface_count():
				var original:=model.surface_get_material(index) as StandardMaterial3D
				if original:
					model.surface_set_material(index,cabinet._varnish(original,original.resource_name.get_slice(".",0)))
			stock[String(node.name)]=model
		piece.free()
	_place(self,"JambHead",Vector3.ZERO)
	for side in [-1.,1.]:
		var pin:=Node3D.new()
		pin.name="Port" if side<0. else "Starboard"
		add_child(pin)
		pin.position=Vector3(side*AXIS_X,0.,AXIS_Z)
		hinges.append(pin)
		var origin:=Vector3(-side*AXIS_X,0.,FACE_Z)
		var panel:=_place(pin,"MullionedLeaf",origin)
		if side<0.:panel.rotation.y=PI
		else:
			_place(pin,"Astragal",origin)
			cabinet._solid(pin,origin+Vector3(.0045,1.731,-.072),Vector3(.041,3.430,.010))
		_place(pin,"HingeL" if side<0. else "HingeR",origin)
		# The body follows the same pin as the panel. Keep the handles solid
		# on both faces without blocking the middle when the leaves open.
		cabinet._solid(pin,origin+Vector3(side*.6855,1.732,0.),Vector3(1.359,3.442,.093))
		cabinet._solid(pin,origin+Vector3(side*.175,1.152,0.),Vector3(.061,.456,.234))
	open(0.)

func _place(parent:Node3D,key:String,at:Vector3)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.name=key
	piece.mesh=stock[key]
	parent.add_child(piece)
	piece.position=at
	return piece

func open(amount:float)->void:
	var fraction:=clampf(amount,.0,1.)
	if fraction==swept or hinges.size()!=2:return
	swept=fraction
	hinges[0].rotation.y=ARC*fraction
	hinges[1].rotation.y=-ARC*fraction
