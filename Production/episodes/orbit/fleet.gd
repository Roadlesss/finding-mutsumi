extends RefCounted
const SOURCE="res://episodes/orbit/fleet.cast"
const SKIN=preload("res://episodes/orbit/alloy.gdshader")
const ROOT="res://episodes/orbit/plating/"
const SHEETS={
	"brushed":[Vector2(1.14,.77),.553,.762,1.47,.65],
	"hull":[Vector2(2.82,2.15),.692,.576,1.66,.32],
	"deck":[Vector2(3.75,3.75),.373,.622,1.17,.31],
	"gilded":[Vector2(.91,1.19),.846,.782,1.23,.57]
}
const LIGHTS={"flare":2.852,"march":1.397,"burn":3.41,"cabin":2.67,"iris":3.04,"flux":3.41,"star":2.63,"red":2.85,"charge":3.2,"lens":1.53,"flame":2.28,"jet":1.68,"rim":.62}
const SIGNALS=["30e2ef","ff4154","ffaa4d","a087ff","65ffab","ecfdff","2390f0","f97ccd"]
static var pieces:={}
static var paints:={}
static var palette:={}
static var scans:={}

static func scan(key:String,map:String)->Texture2D:
	var id:=key+"_"+map
	if not scans.has(id):
		scans[id]=preload("res://set/reel_stock.gd").texture(ROOT+id+".jpg",map=="normal")
	return scans[id]

static func metal(key:String,col:String,deck:=false)->Material:
	var id:=key+col+("D" if deck else "")
	if paints.has(id):return paints[id]
	var mat:=ShaderMaterial.new()
	mat.shader=SKIN
	mat.set_shader_parameter("base",scan(key,"tone"))
	mat.set_shader_parameter("grooves",scan(key,"normal"))
	mat.set_shader_parameter("roughness",scan(key,"rough"))
	mat.set_shader_parameter("metal",scan(key,"metal"))
	mat.set_shader_parameter("occlusion",scan(key,"ao"))
	mat.set_shader_parameter("color",Color(col))
	mat.set_shader_parameter("deck",1. if deck else .0)
	for i in 5:mat.set_shader_parameter(["repeat_size","chemistry","reflectance","grain","polish"][i],SHEETS[key][i])
	paints[id]=mat
	return mat

static func setup():
	if not pieces.is_empty():return
	_read_sections(SOURCE)

static func dockyard():
	setup()
	if not pieces.has("BoardingDeck"):
		_read_sections("res://episodes/orbit/citadel.cast")

static func _read_sections(archive:String):
	var lib:=preload("res://set/reel_stock.gd").model(archive)
	if not lib:return
	for mesh in lib.find_children("*","MeshInstance3D",true,false):
		var title:=str(mesh.name)
		var group:=title.get_slice("__",0)
		var finish:=title.get_slice("__",1)
		if not pieces.has(group):pieces[group]=[]
		pieces[group].append([mesh.mesh,finish])
		if not palette.has(finish):palette[finish]=mesh.mesh.surface_get_material(0)
	lib.free()

static func finish(kind:String,variant:int)->Material:
	var template:StandardMaterial3D=palette[kind]
	var color:=template.albedo_color.to_html(false)
	if kind=="flux" and variant>=0:color=SIGNALS[variant]
	if LIGHTS.has(kind):
		var key:=kind+color
		if not paints.has(key):
			var m:=StandardMaterial3D.new()
			m.albedo_color=Color(color)
			m.emission_enabled=true
			m.emission=Color(color)
			m.emission_energy_multiplier=LIGHTS[kind]*.723
			m.roughness=.17
			paints[key]=m
		return paints[key]
	if kind in ["opal","canopy","gasket","glass","rubber"]:return template
	if kind in ["carrier","combat","runway","cast","burnish","trim","blued"]:return metal("hull" if kind in ["carrier","runway","cast","blued"] else "brushed",color,true)
	if kind in ["pearl","graphite","oxide","navy","coral","azure","slate","ice","indigo","ceramic","billet","cinnabar","oxideRed"]:return metal("hull",color)
	if kind in ["gold","brass","copper","saffron"]:return metal("gilded",color)
	if kind=="deck":return metal("deck",color)
	return metal("brushed",color)

static func linked(parent:Node3D,group:String,frames:Array,variant:=-1):
	if frames.is_empty():return
	setup()
	if not pieces.has(group):
		push_error("Unknown hull "+group)
		return
	for part in pieces[group]:
		var m:GeometryInstance3D
		if frames.size()==1:
			m=MeshInstance3D.new()
			m.mesh=part[0]
			m.transform=frames[0]
		else:
			var copies:=MultiMesh.new()
			copies.transform_format=MultiMesh.TRANSFORM_3D
			copies.mesh=part[0]
			copies.instance_count=frames.size()
			for i in frames.size():copies.set_instance_transform(i,frames[i])
			m=MultiMeshInstance3D.new()
			m.multimesh=copies
		parent.add_child(m)
		m.material_override=finish(part[1],variant)
		if group in ["Lance","Anchor","CrashRail","ShutterL","ShutterR"] and m.material_override is ShaderMaterial:
			m.set_instance_shader_parameter("cold_work",1. if group=="Anchor" else .846)
		if group in ["Keel","Motorway","Channel","Manifold","Sole","Gangway"] and m.material_override is ShaderMaterial:
			m.set_instance_shader_parameter("flight_deck",1.)
		if LIGHTS.has(part[1]):m.cast_shadow=0

static func make(parent:Node3D,kind:String,p:=Vector3.ZERO,span:=Vector3.ONE,variant:=-1)->Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=p
	linked(n,kind,[Transform3D(Basis.from_scale(span),Vector3.ZERO)],variant)
	return n
