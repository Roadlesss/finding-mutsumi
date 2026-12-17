extends RefCounted
# BR textile bolts. All measures are fabric repeats in metres.
# Albedo and RG tangent normal/B roughness/A metallic use the same warp.
const REPEATS:={
	"floret":.208,"garnet":.160,"peony":.192,"silk":.176,"sugar":.200,
	"oak":.192,"melton":.208,"hood":.208,"college":.220,"race":.148,
	"glove":.160,"aurum":.122,"worsted":.235,"slub":.216,"gridstop":.162
}
const THREADS:=["silk","floret","garnet","peony","sugar","oak","melton","hood","college","race","glove","aurum","worsted","slub","gridstop"]
static var rolls:={}
static func _bolt(key:String)->Array:
	if rolls.has(key):return rolls[key]
	var result:=[]
	for suffix:String in ["_dye.jpg","_nrm.png"]:
		var plate:=preload("res://set/reel_stock.gd").texture("res://actors/brocade/"+key+suffix)
		if not plate or plate.get_size()!=Vector2(2048,2048):
			push_error("Missing PBR cloth map "+key+suffix)
			return []
		result.append(plate)
	rolls[key]=result
	return result

static func dress(m:ShaderMaterial,material:String,actor:String)->bool:
	if not "_Loom_" in material:return false
	var key:=material.get_slice("_Loom_",1).get_slice("_",0)
	if not REPEATS.has(key):return false
	var reel:=_bolt(key)
	if reel.is_empty():return false
	m.set_shader_parameter("weft",reel[0])
	m.set_shader_parameter("relief",reel[1])
	m.set_shader_parameter("weft_scale",REPEATS[key])
	m.set_shader_parameter("bolt",THREADS.find(key)+1)
	# Dye shifts are linear light multipliers for the dark side of a fold.
	var undertone:Color={
		"uika":Color(.73,.38,.56),"anon":Color(.82,.47,.64),"sakiko":Color(.37,.54,.87),
		"mutsumi":Color(.75,.55,.50),"tomori":Color(.45,.59,.86),"raana_bay":Color(.42,.71,.67),
		"umiri":Color(.37,.56,.71),"nyamu":Color(.77,.58,.70),"taki":Color(.66,.44,.62),
		"soyo":Color(.52,.69,.64)
	}.get(actor,Color(.59,.55,.73))
	m.set_shader_parameter("undertone",Vector3(undertone.r,undertone.g,undertone.b))
	return true
