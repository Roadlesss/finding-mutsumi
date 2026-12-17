extends RefCounted

# This set owns its own CC0 swatches and look development. Each physical
# sample is kept at 2K with a right-handed normal and a separate roughness.
const ROOT:="res://episodes/moss/fibres/"
const FINISH:=preload("res://episodes/moss/burnish.gdshader")
# Preserve the hue of enamels while keeping their paper/linen tooth.
const SOURCE:={"ivory":"paper","black":"paper","glaze":"paper","sugar":"felt","plaster":"soil","cocoa":"case","ink":"paper"}
const TABLE:={
	"glaze":[.287,.864,.079,.232,.035,.662],
	"sugar":[.238,.691,.726,.685,.017,.064],
	"plaster":[.781,.554,.437,.732,.009,.015],
	"cocoa":[.253,.194,.272,.41,.029,.153],
	"ink":[.286,.864,.182,.51,.029,.092],
	"cherry":[.83,.128,.42,.355,.026,.15],
	"floor":[2.24,.455,.58,.48,.035,.23],
	"paper":[.32,.864,.56,.72,.016,.03],
	"case":[.32,.39,.58,.55,.011,.015],
	"brocade":[.69,.181,.57,.72,.018,.04],
	"brass":[.48,.611,.25,.226,.61,.09],
	"ivory":[.48,.864,.045,.147,.052,.84],
	"black":[.48,.864,.032,.089,.227,.94]
}
static var swatches:={}
static var shades:={}

static func sample(kind:String,key:String)->Texture2D:
	var id:=kind+"_"+key
	if swatches.has(id):return swatches[id]
	var tex:=preload("res://set/reel_stock.gd").texture(ROOT+id+".jpg",key=="normal",true,true)
	swatches[id]=tex
	return tex

static func pigment(kind:String,hue:Color)->ShaderMaterial:
	var id:=kind+hue.to_html()
	if shades.has(id):return shades[id]
	var s:=ShaderMaterial.new()
	s.resource_name=kind+"_"+hue.to_html()
	s.shader=FINISH
	var item:Array=TABLE[kind]
	var material:String=SOURCE.get(kind,kind)
	s.set_shader_parameter("grain",sample(material,"tone"))
	s.set_shader_parameter("ridge",sample(material,"normal"))
	s.set_shader_parameter("gloss",sample(material,"rough"))
	s.set_shader_parameter("hue",hue)
	var fleck:="brass" if kind=="brass" else ("felt" if kind in ["brocade","sugar"] else "paper")
	s.set_shader_parameter("bead",sample(fleck,"normal"))
	s.set_shader_parameter("dust",sample(fleck,"rough"))
	s.set_shader_parameter("style",{"cherry":1,"floor":2,"paper":3,"brocade":4,"brass":5,"ivory":6,"black":7,"glaze":8,"sugar":9,"plaster":10,"cocoa":11,"ink":12}.get(kind,0))
	var labels:=["width","midtone","relief","varnish","alloy","lacquer"]
	for i in labels.size():s.set_shader_parameter(labels[i],item[i])
	shades[id]=s
	return s
