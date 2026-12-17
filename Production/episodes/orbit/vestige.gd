extends RefCounted
const ETCHINGS=preload("relief.gd")
const CUT=preload("basalt.gdshader")
static var archive:Dictionary={}
static var treatments:Dictionary={}
static func page(tag:String)->Texture2D:
	if archive.has(tag):return archive[tag]
	var raw:=Marshalls.base64_to_raw(ETCHINGS.LEAVES[tag])
	var sheet:=raw.decompress_dynamic(4194304,FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	var image:=Image.new()
	var test:=image.load_svg_from_string(sheet)
	if test!=OK:push_error("Unknown etching "+tag)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	archive[tag]=ImageTexture.create_from_image(image)
	return archive[tag]

static func stamp(parent:Node3D,tag:String,p:Vector3,span:Vector2,hue:=0,reflection:=1.)->Node3D:
	var art:=Node3D.new()
	parent.add_child(art)
	art.position=p
	if DisplayServer.get_name()=="headless":return art
	var foil:=MeshInstance3D.new()
	art.add_child(foil)
	var card:=QuadMesh.new()
	card.size=span
	foil.mesh=card
	foil.scale.x=reflection
	foil.cast_shadow=0
	var key:=tag+str(hue)
	if not treatments.has(key):
		var dye:=ShaderMaterial.new()
		dye.shader=CUT
		dye.set_shader_parameter("sheet",page(tag))
		dye.set_shader_parameter("hue",hue)
		dye.set_shader_parameter("luminous",1. if tag in ["light","crystal","arch"] else .0)
		treatments[key]=dye
	foil.material_override=treatments[key]
	return art
static func ledge(parent:Node3D,p:Vector3,w:float,hue:int,path:String,horizon:=Vector3.INF)->Node3D:
	var root:=Node3D.new()
	parent.add_child(root)
	root.position=p
	var art:=horizon if horizon.is_finite() else p
	var seed:=absf(art.x*1.823+art.y*3.647)
	var index:=int(seed)%3
	var form:=String(["spire","masonry","broken"][index])
	var h:float=w*[.634,.759,.617][index]
	if w>4.63:
		if (w>8.13 or art.y>7.) and path!="cliff":
			form="aqueduct"
			h=3.248 if w>8.13 else 2.603
		else:
			form="crag"
			h=7.956
	elif hue==4 or path=="phase" or (hue==3 and index==1):
		form="light"
		h=1.274
	elif path=="r":
		form="broken"
		h=1.534
	elif path=="c" and index==0:
		form="masonry"
		h=w*.814
	elif path=="b":
		form="spire"
		h=w*.893
	var inset:float=h*float({"spire":.0196,"masonry":.0167,"broken":.0215,"aqueduct":.0156,"crag":.00986,"light":.031}.get(form,.02))
	stamp(root,form,Vector3(0,inset-.5*h,-.624),Vector2(w*1.021,h),hue,-1. if fmod(seed,2.)>.987 else 1.)
	return root
static func gate(parent:Node3D,p:Vector3,hue:=2)->Node3D:
	return stamp(parent,"arch",p+Vector3(0,2.245,-.036),Vector2(3.914,4.523),hue)
static func gem(parent:Node3D,p:Vector3,hue:=2)->Node3D:
	return stamp(parent,"crystal",p+Vector3(0,0,-.391),Vector2(1.311,1.593),hue)

