extends RefCounted
# Units are metres. Each GLB part has its pivot at its mechanical joint.
const FILE:="res://episodes/gala/concierge.case"
const LENS:=preload("res://episodes/gala/footlight.gdshader")
static var templates:={}
static func _load():
	var model:=preload("res://set/reel_stock.gd").model(FILE)
	if not model:return
	var palette:={}
	for m:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var geo:=m.mesh
		var token:=String(m.name).trim_prefix("Art_")
		templates[token]=[geo,m.transform]
		for k in geo.get_surface_count():
			var mat:=geo.surface_get_material(k) as StandardMaterial3D
			if not mat:continue
			var label:=mat.resource_name
			if not palette.has(mat):
				palette[mat]=true
				mat.emission_enabled=true
				mat.emission=mat.albedo_color
				mat.emission_energy_multiplier=1.45 if label in ["Watch","Pearl"] else (.73 if label=="Glass" else (.25 if mat.metallic>.4 else .126))
				mat.metallic*=.72
	model.free()

static func dress(parent:Node3D,role:String):
	if templates.is_empty():_load()
	var prefix:=role+"_"
	for token:String in templates:
		if not token.begins_with(prefix):continue
		var m:=MeshInstance3D.new()
		m.name=token.trim_prefix(prefix)
		m.mesh=templates[token][0]
		m.transform=templates[token][1]
		parent.add_child(m)

static func footprint(parent:Node3D,place:Vector3,dims:Vector2,shadow:=false):
	var m:=MeshInstance3D.new()
	m.name="ContactShadow"
	var plane:=PlaneMesh.new()
	plane.size=dims
	m.mesh=plane
	var mat:=ShaderMaterial.new()
	mat.shader=LENS
	mat.render_priority=1
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position=place
	parent.add_child(m)

static func page(actor:Node3D,t:float):
	# He sees the glass slip, follows it down, then looks up into the lens.
	var spill:=smoothstep(.38,.79,t)
	var recoil:=smoothstep(.87,1.17,t)
	var caught:=smoothstep(1.21,1.86,t)
	var double_take:=sin((t-1.9)*5.2)*smoothstep(1.9,2.1,t)*(1.-smoothstep(2.71,3.17,t))
	actor.get_node("Mask").rotation=Vector3(.41*spill-.97*caught,-.51*spill+.35*caught+.43*double_take,.075*spill+.19*caught)
	actor.get_node("Tray").rotation=Vector3(.29*spill-.11*caught,0.,.23*spill-.29*recoil)
	actor.get_node("Glove").rotation=Vector3(-.27*recoil-.23*caught,-.44*recoil,.15*spill+.39*recoil-.12*caught+.045*double_take)

