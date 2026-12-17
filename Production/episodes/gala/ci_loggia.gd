extends RefCounted
# Right-hand line in local coordinates. Mirror the very same points into the west loggia.
const Art=preload("res://prologue/joinery.gd")
const Silk=preload("res://episodes/gala/palace/silk.gd")
const Stock=preload("res://set/reel_stock.gd")
const Outline="res://episodes/gala/ci_balcony.cast"
const CENTER=-111.12
const LEVEL=4.86
const HALF=6.74
const EXTENSION=3.31
const OLD_EDGE=11.652
const STEPS=96
static var opened:ArrayMesh
static var stock:PackedScene
static var balcony_materials:Dictionary

static func _edge(u:float)->float:
	var arc:=cos(PI*u/(2.*HALF))
	return OLD_EDGE-EXTENSION*arc*arc

static func edge_at(z:float)->float:
	return _edge(clampf(z-CENTER,-HALF,HALF))

static func _crest(u:float)->float:
	return 1.066-.182*exp(-.433*u*u)

static func _face(verts:PackedVector3Array,a:Vector3,b:Vector3,c:Vector3,d:Vector3):
	verts.append_array(PackedVector3Array([a,b,c,a,c,d]))

static func _mask(salon:Node3D,side:float):
	var vertices:=PackedVector3Array()
	for j in STEPS:
		var u:float=lerpf(-HALF,HALF,float(j)/STEPS)
		var v:float=lerpf(-HALF,HALF,float(j+1)/STEPS)
		var a:=Vector3(side*_edge(u),.0,u)
		var b:=Vector3(side*_edge(v),.0,v)
		var inside:=Vector3.RIGHT*side*.058
		var heel:=Vector3.LEFT*side*.103
		var down:=Vector3.DOWN*.329
		var ha:=Vector3.UP*(_crest(u)+.054)
		var hb:=Vector3.UP*(_crest(v)+.054)
		_face(vertices,a+heel,b+heel,Vector3(side*11.71,.0,v),Vector3(side*11.71,.0,u))
		_face(vertices,a+heel+down,b+heel+down,b+heel,a+heel)
		_face(vertices,a+inside,a+inside+ha,b+inside+hb,b+inside)
		_face(vertices,a-inside,a-inside+ha,b-inside+hb,b-inside)
		_face(vertices,a-inside+ha,b-inside+hb,b+inside+hb,a+inside+ha)
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(vertices)
	var solid:=StaticBody3D.new()
	solid.name="ViewingRail"
	salon.add_child(solid,true)
	solid.position=Vector3(.0,LEVEL,CENTER)
	var collision:=CollisionShape3D.new()
	collision.shape=shape
	solid.add_child(collision)
	# Straight section before the bow, up to the north stair.
	Art.solid(salon,Vector3(side*OLD_EDGE,LEVEL+.508,-101.01),Vector3(.144,1.072,6.772))

static func clear_rail(m:MeshInstance3D):
	# Keep the stairs, inlaid runner, columns and entire cornice of the original gallery.
	# Only the projecting balusters on the open four bays are absent in this variant.
	if opened:
		m.mesh=opened
		return
	opened=ArrayMesh.new()
	var geo:=m.mesh
	for j in geo.get_surface_count():
		var pack:=geo.surface_get_arrays(j)
		var pts:PackedVector3Array=pack[Mesh.ARRAY_VERTEX]
		var old:PackedInt32Array=pack[Mesh.ARRAY_INDEX]
		if old.is_empty():
			old.resize(pts.size())
			for k in pts.size():old[k]=k
		var idx:=PackedInt32Array()
		idx.resize(old.size())
		var n:=0
		for k in range(0,old.size(),3):
			var a:=pts[old[k]]
			var b:=pts[old[k+1]]
			var c:=pts[old[k+2]]
			if maxf(a.x,maxf(b.x,c.x))< -1.095 and maxf(a.y,maxf(b.y,c.y))>.008:continue
			idx[n]=old[k]
			idx[n+1]=old[k+1]
			idx[n+2]=old[k+2]
			n+=3
		if not n:continue
		idx.resize(n)
		pack[Mesh.ARRAY_INDEX]=idx
		opened.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,pack)
		opened.surface_set_material(opened.get_surface_count()-1,geo.surface_get_material(j))
	m.mesh=opened

static func install(salon:Node3D,side:float):
	if not balcony_materials:
		var jewel:=StandardMaterial3D.new()
		jewel.albedo_color=Color("ffe4bf")
		jewel.emission_enabled=true
		jewel.emission=Color("ffb45a")
		jewel.emission_energy_multiplier=5.8
		jewel.rim_enabled=true
		jewel.rim=.783
		jewel.roughness=.164
		balcony_materials={
			"nero":Silk.stone(2),
			"bronze":Silk.dyed("metal",Color("b57139")),
			"gold":Silk.dyed("metal",Color("ffcc65")),
			"oak":Silk.dyed("oak",Color("451723")),
			"citrine":jewel,
			"claret":Silk.dyed("metal",Color("971439"))}
	var loge:Node3D
	if stock:loge=stock.instantiate() as Node3D
	else:
		loge=Stock.model(Outline)
		stock=PackedScene.new()
		stock.pack(loge)
	var source:=loge.find_children("*","MeshInstance3D",true,false)
	for piece in source:
		var kind:=String(piece.name).get_slice("__",1)
		piece.material_override=balcony_materials.get(kind,balcony_materials.bronze)
	loge.name="EastBox" if side>.0 else "WestBox"
	salon.add_child(loge)
	loge.position=Vector3(.0,LEVEL,CENTER)
	loge.scale.x=side
	_mask(salon,side)
