extends RefCounted

const finish=preload("res://set/fittings.gdshader")
const LIB={
	"hide":["brown_leather",.400,.200,.52,.48,.06],
	"linen":["rough_linen",.271,.645,.29,.76,0.],
	"metal":["Metal032",.500,.523,.26,.305,.53],
	"velvet":["velour_velvet",.284,.29,.28,.83,.02],
	"oak":["mocha_oak_veneer",1.,.598,.51,.41,.06],
	"parquet":["herringbone_parquet",3.4,.454,.46,.44,.08]
}
static var cache:={}
static var coats:={}
static func sample(family:String,channel:String)->Texture2D:
	var id:String=LIB[family][0]+"_"+channel
	if not cache.has(id):
		var p="res://set/surfaces/"+id+".jpg"
		cache[id]=preload("res://set/reel_stock.gd").texture(p,channel=="normal")
	return cache[id]
static func pigment(family:String,paint:Color):
	var key=family+paint.to_html()
	if coats.has(key):return coats[key]
	var m=ShaderMaterial.new()
	m.shader=finish
	var tex=LIB[family]
	m.set_shader_parameter("hue",paint)
	m.set_shader_parameter("grain",sample(family,"tone"))
	m.set_shader_parameter("wave",sample(family,"normal"))
	m.set_shader_parameter("wear",sample(family,"rough"))
	m.set_shader_parameter("span",tex[1])
	m.set_shader_parameter("luma",tex[2])
	m.set_shader_parameter("emboss",tex[3])
	m.set_shader_parameter("rough",tex[4])
	m.set_shader_parameter("metal",tex[5])
	m.set_shader_parameter("floorboards",family=="parquet")
	coats[key]=m
	return m

static func customize(ob:MeshInstance3D,i:int,material:StandardMaterial3D):
	var name=String(ob.name).get_slice("_",0)
	var c=String(material.resource_name).get_slice(".",0)
	var kind:=""
	if c in ["brass","gold"]:kind="metal"
	elif c in ["cord","chord","tan","camel","amber","lining","ink"] and name in ["Carryall","Receiver","Trunk","CallBoard"]:kind="hide"
	elif name=="Cyclorama" and c=="plum":kind="velvet"
	elif name in ["Desk","Service","Talkback","LampFoot","Console"] and c in ["cream","amber","tan","chord"]:kind="oak"
	elif name=="Lamp" and c=="red":kind="linen"
	elif name=="Console" and c=="marine":kind="hide"
	elif name=="Trunk" and c in ["glass","shade"]:kind="metal"
	if kind!="":ob.set_surface_override_material(i,pigment(kind,material.albedo_color))
	elif c not in ["ink","light","bulb","glow","screen"]:
		ob.set_surface_override_material(i,preload("res://prologue/millwork.gd").prop(material))
static func fabric(m:ShaderMaterial,key:String):
	var group=""
	if key in ["Knit","Cloth","Sock"]:group="linen"
	if key in ["Leather","Shoe"]:group="hide"
	if group.is_empty():return
	m.set_shader_parameter("weft",sample(group,"tone"))
	m.set_shader_parameter("thread_normal",sample(group,"normal"))
	m.set_shader_parameter("weft_scale",LIB[group][1])
	m.set_shader_parameter("weft_luma",LIB[group][2])
