extends RefCounted

# Express-only scans. Units are metres, so the grain never stretches when
# the cabin or a luggage node is rebased on crossing the gangway.
const STOCK={
	"wall":[0,Vector2(1.124,.887)],
	"nap":[1,Vector2(.277,.269)],
	"brass":[2,Vector2(.434,.434)],
	"board":[3,Vector2(1.873,1.024)],
	"brocade":[4,Vector2(.592,.902)],
	"velour":[5,Vector2(.347,.352)]
}
const SHELL=preload("res://episodes/rail/saloon.gdshader")
const DIR="res://episodes/rail/surfaces/"
static var loads:={}
static var library:={}

static func load_map(key:String,channel:String)->Texture2D:
	var id:=key+"_"+channel
	if not loads.has(id):
		loads[id]=preload("res://set/reel_stock.gd").texture(DIR+id+".jpg",channel=="normal")
	return loads[id]

static func dye(key:String,col:String)->ShaderMaterial:
	var id:=key+col
	if library.has(id):return library[id]
	var m:=ShaderMaterial.new()
	m.shader=SHELL
	m.set_shader_parameter("grain",load_map(key,"tone"))
	m.set_shader_parameter("relief",load_map(key,"normal"))
	m.set_shader_parameter("wear",load_map(key,"rough"))
	m.set_shader_parameter("pigment",Color(col))
	m.set_shader_parameter("finish",STOCK[key][0])
	m.set_shader_parameter("span",STOCK[key][1])
	if key in ["nap","brocade","velour"]:
		m.set_shader_parameter("brush",load_map(key,"flow"))
		m.set_shader_parameter("fur",load_map(key,"nap"))
	elif key=="brass":
		m.set_shader_parameter("foil",load_map(key,"metal"))
	library[id]=m
	return m

