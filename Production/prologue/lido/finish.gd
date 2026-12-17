extends RefCounted
# A separate set of surfaces for the soundstage. UVs are in metres on the set.
const SHADER=preload("res://prologue/lido/plaster.gdshader")
static var paints:Dictionary={}
static var cache:Dictionary={}

static func layer(id:String,label:String)->Texture2D:
	var source="res://prologue/lido/"+id+"_"+label+".jpg"
	if not cache.has(source):
		cache[source]=preload("res://set/reel_stock.gd").texture(source,label=="normal")
	return cache[source]

static func coat(kind:int,shade:=Color.WHITE)->ShaderMaterial:
	var key=str(kind)+shade.to_html()
	if paints.has(key):return paints[key]
	var data=["hangar_concrete_floor","concrete_wall_006","blue_painted_planks","denim_fabric_05"][kind]
	var m=ShaderMaterial.new()
	m.shader=SHADER
	m.set_shader_parameter("ink",shade)
	m.set_shader_parameter("style",kind)
	for l in ["base","normal","rough","ao"]:m.set_shader_parameter("map_"+l,layer(data,l))
	paints[key]=m
	return m
