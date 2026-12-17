extends RefCounted
# Interfaces to the two gilded-room shaders. Source photographs ship in this folder.
const STONE=preload("res://episodes/gala/marble.gdshader")
const TEXTILE=preload("res://episodes/gala/palace/brocade.gdshader")
static var sheets:={}
static var finishes:={}
static var dye:={}
static var stones:={}
static func read(id:String,kind:String)->ImageTexture:
	var key="res://episodes/gala/palace/"+id+"_"+kind+".jpg"
	if not sheets.has(key):
		sheets[key]=preload("res://set/reel_stock.gd").texture(key,kind=="normal")
	return sheets[key]

static func _apply(m:ShaderMaterial,id:String,prefix:="sheet_"):
	for kind in ["tone","normal","rough"]:m.set_shader_parameter(prefix+kind,read(id,kind))

static func stone(index:int)->ShaderMaterial:
	if stones.has(index):return stones[index]
	var m=ShaderMaterial.new()
	m.shader=STONE
	m.set_shader_parameter("finish",index)
	_apply(m,"Ice001" if index==1 else "Marble012")
	_apply(m,"Marble006","obsidian_")
	stones[index]=m
	return m

static func dyed(fabric:String,c:Color):
	var name=fabric+"#"+c.to_html()
	if finishes.has(name):return finishes[name]
	var m=ShaderMaterial.new()
	m.shader=TEXTILE
	var stock="crepe_satin"
	var kind=0
	if fabric=="wall":
		stock="Paper002"
		kind=1
	elif fabric=="velvet":
		stock="Fabric028"
		kind=2
	elif fabric=="metal":
		kind=3
		stock="metal_plate_02"
	elif fabric=="oak":
		kind=4
		stock="metal_plate_02"
	elif fabric=="ceramic":kind=5
	elif fabric=="wax":kind=6
	_apply(m,stock)
	if kind in [3,4]:m.set_shader_parameter("inlay",read(stock,"occlusion"))
	m.set_shader_parameter("color",c)
	m.set_shader_parameter("kind",kind)
	finishes[name]=m
	return m

static func glass(index:int)->ShaderMaterial:
	var id="verre"+str(index)
	if finishes.has(id):return finishes[id]
	var m=ShaderMaterial.new()
	if index==0:
		m.shader=preload("res://episodes/gala/palace/glacier.gdshader")
	else:
		m.shader=preload("res://episodes/gala/palace/verre.gdshader")
		m.set_shader_parameter("kind",index)
	_apply(m,"Ice001")
	finishes[id]=m
	return m

static func finish(n:MeshInstance3D):
	var geo=n.mesh
	if dye.has(geo):return
	for i in geo.get_surface_count():
		var m=geo.surface_get_material(i) as StandardMaterial3D
		if not m:continue
		var key=m.resource_name.get_slice("_",0)
		if key=="hide":
			if not finishes.has("cordovan"):
				var leather=ShaderMaterial.new()
				leather.shader=preload("res://episodes/gala/palace/cordovan.gdshader")
				for pair in [["hide","tone"],["pores","normal"],["arm","arm"]]:
					leather.set_shader_parameter(pair[0],read("leather_red_02",pair[1]))
				finishes.cordovan=leather
			geo.surface_set_material(i,finishes.cordovan)
		elif key in ["oak","velvet","metal","linen"]:geo.surface_set_material(i,dyed(key,m.albedo_color))
		elif key in ["Oxidized","Masque","Frost","Bistre"]:geo.surface_set_material(i,dyed("metal",m.albedo_color))
		elif key in ["Ivory","Porcelaine","Limestone","Blush"]:geo.surface_set_material(i,dyed("ceramic",m.albedo_color))
		elif key in ["Bordeaux","Rosemary","Yew","Yewberry","Wax","Cacao","Cherries","Pistache","Needles","Prune","Fig","Cider","Sauvignon","Brioche","Bergamot","Groseille","Bottle","Paper","Dry"]:geo.surface_set_material(i,dyed("wax",m.albedo_color))
		elif key=="Bole":geo.surface_set_material(i,dyed("oak",m.albedo_color))
		var crystal=["Ice","Crystal","Mirror","Silver"].find(key)
		if key=="Frozen":crystal=0
		if crystal>=0:geo.surface_set_material(i,glass(crystal))
		if key in ["Marmo","Nero"]:geo.surface_set_material(i,stone(3 if key=="Marmo" else 2))
	dye[geo]=true
