extends RefCounted

const DECK=preload("res://prologue/lido/finish.gd")
const VARNISH=preload("res://prologue/lido/lacquer.gdshader")
const CASE="res://set/maritime.case"
const PRINT="res://prologue/lido/props/"
const WOOD=["walnut","macassar","cherry","inlay","amberwood","varnish","scotch","camel","chord"]
const CAST=["cast","green","clearcoat","steel","solder","knurled","dusk","rouge","navy","marine","teal","charcoal"]
const NICKEL=["brass","gold","silver","nickel","edge","bronzed","gilt","yellowmetal","brushed","inlay_light"]
const LIT={"neon":1.32,"silvergel":1.04,"redpill":.96,"glow":2.4,"light":1.13,"screen":.84,"ruby":.64}
var paints:Dictionary={}
var theme:=0

func decorate(source:StandardMaterial3D)->Material:
	var key=String(source.resource_name).get_slice(".",0)
	if paints.has(key):return paints[key]
	if not key in WOOD and not key in CAST and not key in NICKEL:
		if LIT.has(key):
			source.emission_enabled=true
			source.emission=source.albedo_color
			source.emission_energy_multiplier=LIT[key]
		source.cull_mode=BaseMaterial3D.CULL_DISABLED
		paints[key]=preload("res://prologue/millwork.gd").prop(source)
		return paints[key]
	var kind=0 if key in WOOD else (1 if key in CAST else 2)
	var shade=ShaderMaterial.new()
	shade.shader=VARNISH
	shade.resource_name=key
	shade.set_shader_parameter("varnish",kind)
	shade.set_shader_parameter("ink",source.albedo_color)
	shade.set_shader_parameter("gloss",Vector2(source.metallic,source.roughness))
	shade.set_shader_parameter("grain_bias",float(key.hash()%237)*.019)
	var code="props/"+["lacquered_cherry_wood","blue_metal_plate","metal_plate_02"][kind]
	for channel in ["base","rough","normal","ao"]:
		shade.set_shader_parameter("map_"+channel,DECK.layer(code,channel))
	paints[key]=shade
	return shade

func object(path:String)->Node3D:
	return preload("res://set/reel_stock.gd").model(path,true)

func prepare(kit:Dictionary,path:=CASE):
	var setpieces=object(path)
	for child in setpieces.find_children("*","MeshInstance3D",true,false):
		var mesh:Mesh=child.mesh
		for fi in mesh.get_surface_count():
			var swatch:StandardMaterial3D=mesh.surface_get_material(fi)
			if swatch:mesh.surface_set_material(fi,decorate(swatch))
		kit[String(child.name).trim_suffix("_surface")]=mesh
	setpieces.free()

func rental(n:Node,ref_name:String,at:Vector3,az:=0.,scale_m:=1.)->Node3D:
	var real=object(PRINT+ref_name+".glb")
	real.position=at
	real.rotation.y=az
	real.scale=Vector3.ONE*scale_m
	n.add_child(real)
	return real
