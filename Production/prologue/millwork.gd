extends RefCounted

# Opaque architectural trim only. Emissive fittings, theatrical gels, readable
# lettering, hand-painted sprites and player-held items keep their own passes.
const LIDO=preload("res://prologue/lido/finish.gd")
const SCHOOL=preload("res://prologue/campus/pigment.gd")
const GRAIN=preload("res://prologue/millwork.gdshader")
enum { PAINT, PLASTER, OAK, BRASS, STEEL, FABRIC, BOARD }
# Keep scenic paint and workshop trim in separate chapter libraries.
const STOCK=[
	["props/metal_plate_02","concrete_wall_006","props/lacquered_cherry_wood","props/metal_plate_02","props/metal_plate_02","denim_fabric_05","blue_painted_planks"],
	["blue_metal_plate","painted_plaster_wall","oak_wood_planks","blue_metal_plate","blue_metal_plate","painted_plaster_wall","wood_floor_worn"]]
# Mean linear luminance from a 48px downsample, to retain the art-directed hues.
const LUMA=[[.0672,.0844,.011,.0672,.0672,.1312,.1251],[.0418,.3806,.2153,.0418,.0418,.3806,.1261]]
const STEP=[.568,2.137,1.18,.381,.58,.383,1.82]
const GLOSS=[.44,.814,.524,.285,.381,.822,.593]
const METAL=[.172,.0,.019,.784,.664,.0,.027]
const TOOTH=[.127,.281,.231,.09,.153,.172,.275]
const CONTRAST=[.157,.119,.288,.166,.21,.151,.316]
const CASTING=["gold","brass","bronze","gilt","button","gold_x","copper","fitting_chrome_x"]
const ANODIZED=["carbon","steel","chrome","nickel","silver","brushed","iron_x","spar_alu_x"]
const CABINET=["varnish","walnut","amber","cord","teak","scotch","camel","chord","cherry","beam_wood_x","door_wood_x"]
const FABRICS=["thread","velour","sail_cloth_x","sail_tape_cream_x","lining","tape","cordovan","curtain","canvas"]
const EXEMPT=["glass","lens","darkglass","light","neon","screen","glow","signal","ruby","silvergel","window_glass_x","ice","bulb","leaf","petal","moss","reed","rose"]
static var cache:Dictionary={}

static func ink(ch:int,code:String,rough:float,metal:float=0.,sea:=false)->ShaderMaterial:
	var id:=PAINT
	match code:
		"ffbd4f","e6a13c","e7b868","bd754e","dc9e51","d08c52","ffc459","d89049","e2cc9d","b4784e":id=BRASS
		"774437","ab6a54","7f5656","bd8954","b77645","b9835b","543e38","28404d","d5a579","d8a478","c98566","a16c4c":id=OAK
		"fffae9","fffbdf","fff7e8","ffefd4","ffefd3","fff3e5","ffedce","f2d5a8","a3d6df","cfeae7","fff6da","afa490","a7c7cf":id=PLASTER
		"123442","2b3448","315463","264353","434954","37444a","2c3d52","273338","1f5363","193c42","27525d","204967","263f47","1c4673":id=STEEL
		"973658","b44852","914b58","cc5a78","d36389","e94d77":id=FABRIC
	if sea and code in ["09617e","fff0c5","13365b","ed5933","09233a","2a6686"]:id=BOARD
	if metal>.48 and id==PAINT:id=STEEL
	return _stock(ch,id,Color(code),rough,metal)

static func prop(src:StandardMaterial3D,sea:=false)->Material:
	if not src or src.albedo_texture or src.emission_enabled or src.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or src.albedo_color.a<.995 or src.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:return src
	var tag:=String(src.resource_name).get_slice(".",0).to_lower()
	if tag.begins_with("clock-tower_"):tag=tag.trim_prefix("clock-tower_")
	if tag.begins_with("sailboat_"):tag=tag.trim_prefix("sailboat_")
	if tag in EXEMPT or tag.begins_with("lace_"):return src
	var family:=PAINT
	if tag in CASTING:family=BRASS
	elif tag in ANODIZED or src.metallic>.54:family=STEEL
	elif tag in CABINET:family=OAK
	elif tag in FABRICS:family=FABRIC
	elif tag in ["quoins_x","cornice_x","alabaster","steps_x"]:family=PLASTER
	elif sea and tag in ["navy","marine","royal","blue","deep","coral"]:family=BOARD
	return _stock(1,family,src.albedo_color,src.roughness,src.metallic)

static func _stock(ch:int,kind:int,tone:Color,rough:float,metal:float)->ShaderMaterial:
	var index:=clampi(ch-1,0,1)
	var sample_id:String=STOCK[index][kind]
	var key:="%d/%d/%s/%.3f/%.3f"%[index,kind,tone.to_html(),rough,metal]
	if cache.has(key):return cache[key]
	var m:=ShaderMaterial.new()
	m.resource_name=sample_id+"_"+tone.to_html(false)
	m.shader=GRAIN
	m.set_shader_parameter("wash",tone)
	m.set_shader_parameter("pitch",STEP[kind])
	m.set_shader_parameter("mid",LUMA[index][kind])
	m.set_shader_parameter("patina",Vector4(lerpf(rough,GLOSS[kind],.71),maxf(metal,METAL[kind]),TOOTH[kind],CONTRAST[kind]))
	m.set_shader_parameter("coated",kind in [OAK,PAINT,BOARD])
	m.set_shader_parameter("salt",float(key.hash()%1573)*.000617)
	if index==0:
		for channel in ["base","normal","rough","ao"]:
			m.set_shader_parameter("stock_"+channel,LIDO.layer(sample_id,channel))
	else:
		for pair in [["base","tone"],["normal","normal"],["rough","rough"]]:
			m.set_shader_parameter("stock_"+pair[0],SCHOOL._surface_map(sample_id,pair[1]))
		if sample_id=="blue_metal_plate":
			m.set_shader_parameter("stock_ao",SCHOOL._surface_map(sample_id,"occlusion"))
	cache[key]=m
	return m
