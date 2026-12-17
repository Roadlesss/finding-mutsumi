extends RefCounted
const J=preload("res://prologue/joinery.gd")
const FILE="res://episodes/develop/Argent.case"
const FOLDER="res://episodes/develop/argent/"
const PBR=preload("res://episodes/develop/argent/bronze.gdshader")
const CELL=preload("res://episodes/develop/argent/paper.gdshader")
const FLUID=preload("res://episodes/develop/argent/fluid.gdshader")
const SHAFT=preload("res://episodes/develop/argent/veil.gdshader")
const MAPS=["grey_tiles","worn_mossy_plasterwall","fabric_pattern_07","rusty_metal_05"]
static var pages:={}
static var glazes:={}
static var treated:={}
static var negatives:={}
static func image(path:String)->Texture2D:
	if pages.has(path):return pages[path]
	pages[path]=preload("res://set/reel_stock.gd").texture(FOLDER+path,path.ends_with("_normal.jpg"))
	return pages[path]

static func archive(i:int)->Texture2D:
	return image("Print%02d.png"%clampi(i,0,9))

static func coating(mode:int,c:Color)->ShaderMaterial:
	var id=str(mode)+c.to_html()
	if glazes.has(id):return glazes[id]
	var m=ShaderMaterial.new()
	m.shader=PBR
	m.set_shader_parameter("mode",mode)
	m.set_shader_parameter("stain",c)
	var effects=["stock","bumps","worn"]
	var kinds=["base","normal","rough"]
	if mode>=4:
		m.set_shader_parameter("pits",image("metal_plate_occlusion.jpg"))
		for j in 3:m.set_shader_parameter(effects[j],image("metal_plate_"+("tone" if j==0 else kinds[j])+".jpg"))
	else:
		for j in 3:m.set_shader_parameter(effects[j],image(MAPS[mode]+"_"+kinds[j]+".jpg"))
	glazes[id]=m
	return m

static func metal(parent:Node3D,id:String,at:=Vector3.ZERO,turn:=.0)->MeshInstance3D:
	var imported=id in ["Cage","Angle"]
	var part=J.put(parent,"caged_hanging_light" if id=="Cage" else ("desk_lamp_arm_01" if imported else id),at,turn,FOLDER+id+".case" if imported else FILE)
	if not treated.has(id):
		for i in part.mesh.get_surface_count():
			var m=part.mesh.surface_get_material(i) as StandardMaterial3D
			if m==null:continue
			var k=["tile","wall","cloth","steel"].find(m.resource_name.get_slice("_",0))
			if m.resource_name in ["Nickel","Copper","Anodised"]:k=4
			elif m.resource_name in ["Bakelite","Enamel","Cinnabar"]:k=5
			elif m.resource_name=="Paper":k=6
			if k>=0:part.mesh.surface_set_material(i,coating(k,m.albedo_color))
			elif imported and m.emission_enabled:
				m.emission=Color("ff4232" if id=="Cage" else "ffe6d6")
				m.emission_energy_multiplier=4.1 if id=="Cage" else 1.73
		treated[id]=true
	return part

static func tray(parent:Node3D,at:Vector3,deep:=false)->MeshInstance3D:
	var ob=metal(parent,"Liquid",at)
	var m=ShaderMaterial.new()
	m.shader=FLUID
	m.set_shader_parameter("phase",at.x*.117+at.z*.19)
	if deep:m.set_shader_parameter("lake",1.)
	ob.material_override=m
	return ob

static func photo(parent:Node3D,at:Vector3,im:Texture2D,size:=Vector2(.852,.47925),sepia:=.043,bend:=.0,holes:=false)->MeshInstance3D:
	var card=MeshInstance3D.new()
	var plane=QuadMesh.new()
	plane.size=size
	if bend!=.0:
		plane.subdivide_width=8
		plane.subdivide_depth=21
		card.extra_cull_margin=absf(bend)+.026
	card.mesh=plane
	var m=ShaderMaterial.new()
	m.shader=CELL
	m.set_shader_parameter("frame",im)
	m.set_shader_parameter("sepia",sepia)
	m.set_shader_parameter("curl",bend)
	m.set_shader_parameter("holes",1. if holes else .0)
	card.material_override=m
	parent.add_child(card)
	card.position=at
	return card

static func beam(p:Node3D,at:Vector3,height:float,start:float,end:float,tint:String,gain:float)->MeshInstance3D:
	var n=MeshInstance3D.new()
	var tube=CylinderMesh.new()
	tube.top_radius=start
	tube.bottom_radius=end
	tube.height=1.
	tube.cap_top=false
	tube.cap_bottom=false
	tube.radial_segments=42
	n.mesh=tube
	var m=ShaderMaterial.new()
	m.shader=SHAFT
	m.set_shader_parameter("strength",gain)
	m.set_shader_parameter("hue",Color(tint))
	n.material_override=m
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(n)
	n.position=at
	n.scale.y=height
	return n
