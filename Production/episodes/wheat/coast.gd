extends RefCounted

# Keep one copy of the seven returning landmarks. Only their chosen meshes,
# not the chapters, sensors or scripts, are shared. Every worn surface here
# uses the headland's own map sets in dawn/.
const SOURCES={
	"coast":"res://episodes/wheat/headland.cast",
	"tune":"res://episodes/gala/palace/Carillon.case",
	"tin":"res://prologue/campus/Wish.case",
	"tower":"res://episodes/wheat/lighthouse.cast",
	"sea":"res://actors/wardrobe/lot15.cast",
	"dress":"res://set/marina.case",
	"school":"res://prologue/School.case",
	"train":"res://episodes/rail/silver.cast",
	"garden":"res://episodes/moss/moss.cast",
	"hall":"res://episodes/gala/Minuit.case",
	"sky":"res://episodes/orbit/fleet.cast",
	"print":"res://episodes/develop/Argent.case"
}
const KEEP={
	"tune":["Coffer","Gear","Lid","Barrel"],
	"tin":["Memory","Lantern"],
	"dress":["Bureau","Perfumery","PowderBrush","Silver","Socket","Opal","MouldedWall","WallLamp","Pilaster","Niche","Jardin","Jade","Floor","Stool","Screen"],
	"sea":["Porpoise","Flukes","Slate","Snap","Stand","Fresnel","Dolly","Wheel0","Wheel1","Wheel2","Wheel3"],
	"school":["BellTower","Sakura","Desk","Panelling","Chime"],
	"train":["RunningCar","Cabin","Luggage","Sidelight","Courser","Bistro","Locker","Reel","Fresnel","Tripod"],
	"garden":["Toadstool","Cup","Saucer","Key","Black","Paper","Buttercup","Daisy","Poppy","Frond","Chair","Lantern","Macaron"],
	"hall":["Arcade","Balustrade","Candelabrum","Chandelier","Column","Rotunda","GardenLight","Swan","Piano","Table","Sweets"],
	"sky":["Corvette","Tower","Meridian","YardWing","Glider","Baywall","Bastion"],
	"print":["Enlarger","Timer","Spool","Clip","Wall","Vault","Safety","Tray"]
}
const ROCKS=["PierGranite","TidalStone","Foundation","Mortar","IvoryRough","IvorySun","IvoryShell","Limestone","brick","quarry","road","cobble","sandwash","chalkstone","shale","porphyry","mortar","dune"]
const CLOTH=["cordage","scarf","canvas","scarlet","stripe","linenblue","terry","velvet","damask","silk","cloth","linen","paper","vellum","drape","wool","Cotton","cotton"]
const LIT=["LuminousFresnel","ColdFresnel","SoftGlass","Glints","flux","jet","star","canopy","Beam","Shade","Opal","Bulb","Light","rubyglass"]
const GRAIN=["Ears","Sheaf","Meadow","Blades","Cornflower"]
const MAPS=["seaside_rock","seaworn_stone_tiles","seaworn_sandstone_brick","rusty_painted_metal","terry_cloth"]
const GLAZE=preload("porcelain.gdshader")
const TILES=preload("saltpath.gdshader")
const AUTO=["Courier","Wheel","RearLight","Steering"]
const ENAMEL=["tealplate","rubyplate","enamel","honey","ivory","IvoryCafe","bottle","fawn","cream","BeaconRed","Navigation","Verdigris","salt"]
const LEAVES=["vine","sprout","clover","petal","petal.001","azalea","bloom","bud","cherry","leaf","tea","matcha","oseed"]
const TIMBER=["plank","larch","cork","timber","cherrywood","cassia","walnut","oak","Wood","Ebony","InkWood"]
var pavement:ShaderMaterial
const WIND=preload("harvest.gdshader")
var fields:Dictionary={}
var ready:Dictionary={}
var dyes:Dictionary={}
var maps:Dictionary={}
var grains:Dictionary={}
var random:=RandomNumberGenerator.new()

func _init():
	random.seed=87436

func _texture(i:int,kind:String)->Texture2D:
	var id:String=MAPS[i]+"_"+kind
	if not maps.has(id):
		maps[id]=preload("res://set/reel_stock.gd").texture("res://episodes/wheat/dawn/"+id+".jpg",kind=="normal")
	return maps[id]

func _ground()->ShaderMaterial:
	if pavement:return pavement
	pavement=ShaderMaterial.new()
	pavement.shader=TILES
	pavement.resource_name="Road / salt, grit and sandstone"
	var layers=[["pigment","grain","rough"],["brick","broken","chalk"],["silt","grit","salt"]]
	for row in 3:
		for layer in 3:
			pavement.set_shader_parameter(layers[row][layer],_texture([1,2,0][row],["base","normal","rough"][layer]))
	return pavement

func _finish(origin:String,obj:String,mat:BaseMaterial3D)->Material:
	if not mat:return null
	var label:=mat.resource_name.trim_suffix(".001")
	var id:=origin+"_"+label
	if label=="road" and obj.begins_with("Road"):return _ground()
	if obj in AUTO:id+=".coach"
	if obj in GRAIN:
		if not grains.has(id):
			var wind:=ShaderMaterial.new()
			wind.shader=WIND
			wind.resource_name=label
			wind.set_shader_parameter("grain",_texture(4,"base"))
			wind.set_shader_parameter("ridge",_texture(4,"normal"))
			wind.set_shader_parameter("hairs",_texture(4,"rough"))
			wind.set_shader_parameter("honey",mat.albedo_color)
			wind.set_shader_parameter("straw",0. if label in ["poppy","seed","olive","fir","cypress"] else 1.)
			grains[id]=wind
		return grains[id]
	if dyes.has(id):return dyes[id]
	if label=="lakeglass":
		var pane:BaseMaterial3D=mat.duplicate()
		pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.albedo_color=Color("83bac642")
		pane.cull_mode=BaseMaterial3D.CULL_DISABLED
		dyes[id]=pane
		return pane
	if label in LIT or mat.emission_enabled or mat.transparency!=0:
		dyes[id]=mat
		return mat
	var stone:=label in ROCKS
	var cloth:=label in CLOTH or label in LEAVES or label=="parchment"
	var wood:=label in TIMBER
	var polished:=label in ENAMEL or (obj in AUTO and label in ["scarlet","guilt","nickel","pewter"])
	var machine:=obj in AUTO
	if polished:cloth=false
	var index:=3
	if cloth:index=4
	elif label in ["IvoryRough","IvorySun","IvoryShell","Limestone","sandwash","road","dune","cobble"]:index=1
	elif label in ["TidalStone","Foundation","Mortar","brick","mortar"]:index=2
	elif stone:index=0
	var m:=ShaderMaterial.new()
	m.shader=GLAZE
	m.resource_name=label
	m.set_shader_parameter("pigment",_texture(index,"base"))
	m.set_shader_parameter("grain",_texture(index,"normal"))
	m.set_shader_parameter("rough",_texture(index,"rough"))
	m.set_shader_parameter("dye",mat.albedo_color)
	m.set_shader_parameter("metal",mat.metallic)
	m.set_shader_parameter("polish",mat.roughness)
	m.set_shader_parameter("size",(3.15 if index==1 else 2.349) if stone else (.437 if cloth else (.819 if machine else 1.339)))
	m.set_shader_parameter("bump",.797 if stone else (.345 if cloth else (.103 if polished else .219)))
	m.set_shader_parameter("strength",.934 if stone else (.49 if cloth else (.243 if polished else .381)))
	m.set_shader_parameter("lacquer",polished)
	m.set_shader_parameter("timber",wood)
	m.set_shader_parameter("cloth",cloth)
	m.set_shader_parameter("bronze",origin=="tower" and not stone)
	m.set_shader_parameter("coach",machine)
	m.set_shader_parameter("patina",_texture(0 if stone else 3,"normal"))
	m.set_shader_parameter("grit",_texture(0 if stone else 3,"rough"))
	m.set_shader_parameter("stone",stone)
	m.set_shader_parameter("masonry",origin=="tower" and stone)
	m.set_shader_parameter("luminosity",1.62 if label.ends_with("light") else .024)
	dyes[id]=m
	return m

func _open(pack:String):
	if ready.has(pack):return
	ready[pack]=true
	var scene:=preload("res://set/reel_stock.gd").model(SOURCES[pack])
	if not scene:return
	for m in scene.find_children("*","MeshInstance3D",true,false):
		var id:=String(m.name).trim_prefix("Art_").trim_suffix("_surface").get_slice("__",0)
		if KEEP.has(pack) and not (id in KEEP[pack]):continue
		id=pack+"/"+id
		var source:Mesh=m.mesh
		for j in source.get_surface_count():
			var prior:Material=source.surface_get_material(j)
			if prior is BaseMaterial3D:
				source.surface_set_material(j,_finish(pack,id.get_slice("/",1),prior))
		if not fields.has(id):fields[id]=[]
		fields[id].append(source)
	scene.free()

func _get_parts(id:String)->Array:
	if "/" not in id:id="coast/"+id
	_open(id.get_slice("/",0))
	if not fields.has(id):
		push_error("No headland mesh "+id)
		fields[id]=[]
	return fields[id]

func place(parent:Node3D,id:String,at:=Vector3.ZERO,spin:=.0,size:=Vector3.ONE)->Node3D:
	var meshes:=_get_parts(id)
	var base:Node3D
	if meshes.size()==1:
		var single:=MeshInstance3D.new()
		single.mesh=meshes[0]
		base=single
	else:
		base=Node3D.new()
		for part in meshes:
			var k:=MeshInstance3D.new()
			k.mesh=part
			base.add_child(k)
	base.name=id.get_slice("/",1) if "/" in id else id
	parent.add_child(base)
	base.position=at
	base.rotation.y=spin
	base.scale=size
	return base

func band(parent:Node3D,id:String,poses:Array,cast:=true):
	if poses.is_empty():return
	for source in _get_parts(id):
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=source
		m.instance_count=poses.size()
		for i in poses.size():m.set_instance_transform(i,poses[i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=m
		node.name=id.get_slice("/",1) if "/" in id else id
		node.extra_cull_margin=.62
		if not cast:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

func scatter(parent:Node3D,id:String,center:Vector3,span:Vector2,num:int,scale0:=1.,cast:=true):
	var points:=[]
	for i in num:
		var x:=random.randf_range(-span.x*.5,span.x*.5)
		var z:=random.randf_range(-span.y*.5,span.y*.5)
		var sz:=scale0*random.randf_range(.79,1.271)
		var angle:=random.randf_range(-PI,PI)
		var trx:=Basis(Vector3.UP,angle).scaled(Vector3(sz,sz*(1.+.085*sin(1.13*x+z)),sz))
		points.append(Transform3D(trx,center+Vector3(x,0,z)))
	band(parent,id,points,cast)

func grow(parent:Node3D,side:float,dense:=true):
	var y:=random.randf_range(-.06,.01)
	var r:=Vector3(side*7.013,y,0.)
	if dense:
		scatter(parent,"Blades",r,Vector2(1.64,12.),61,1.14,false)
		scatter(parent,"Ears",r+Vector3(side*.16,0,0),Vector2(1.24,12.),41,1.09)
		scatter(parent,"Sheaf",r+Vector3(side*1.63,-.08,0),Vector2(3.92,12.),99,1.234)
		scatter(parent,"Cornflower",r+Vector3(side*.198,0,0),Vector2(1.44,11.93),7,1.12)
		return
	scatter(parent,"Meadow",r+Vector3(side*7.78,-.12,0.),Vector2(14.8,12.),143,1.716,false)
	scatter(parent,"Meadow",r+Vector3(side*23.6,-.2,0.),Vector2(17.3,12.),67,2.193,false)
	for j in 2:
		var island:=place(parent,"Bank",r+Vector3(side*(9.137+j*16.48),.12,0.),.0)
		island.rotation.z=side*(.048+.024*j)
		if j>0:island.position.y+=.516

func beacon(parent:Node3D,at:Vector3,yaw:float,scale0:=1.)->Node3D:
	var tower:=Node3D.new()
	parent.add_child(tower)
	tower.name="Beacon"
	tower.position=at
	tower.rotation.y=yaw
	tower.scale=Vector3.ONE*scale0
	place(tower,"tower/Headland")
	return place(tower,"tower/Lantern",Vector3.UP*14.61)

func sway(progress:float,steady:bool,ev:=1.):
	if pavement:pavement.set_shader_parameter("travel",progress)
	for m in grains.values():
		m.set_shader_parameter("travel",progress)
		m.set_shader_parameter("breeze",.58 if steady else 1.)
		m.set_shader_parameter("exposure",ev)

