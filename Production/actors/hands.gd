extends Node3D

# One local coordinate system per item. The tablet and chalk masters use
# millimetres, the cinema camera already inherits camera_prop.body's scale.
const SHADE:=preload("res://prologue/manicure.gdshader")
const REACH_SKIN:=preload("res://prologue/nyamu_reach.gdshader")
const WEAVE:=preload("res://set/surface.gd")
const VIEW:=1<<19
const ROOT:="res://actors/wardrobe/tailor_"
var prop:Node3D
var index:MeshInstance3D
var channel:=-1
var response:=0.

static func load_fit(key:String)->Node3D:
	var path:=ROOT+key+".cast"
	return preload("res://set/reel_stock.gd").model(path)

static func install(parent:Node3D,key:String,units:=.001,energy:=1.)->MeshInstance3D:
	var sleeve=load_fit(key)
	if not sleeve:return null
	parent.add_child(sleeve)
	sleeve.scale=Vector3.ONE*units
	var contact:MeshInstance3D
	var finishes:={}
	for part:MeshInstance3D in sleeve.find_children("*","MeshInstance3D",true,false):
		part.layers=VIEW
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		if part.get_blend_shape_count():contact=part
		for i in part.mesh.get_surface_count():
			var mat:=part.mesh.surface_get_material(i) as StandardMaterial3D
			if not mat:continue
			var family:=mat.resource_name.get_slice("_",0)
			var label:=family+mat.albedo_color.to_html()
			if not finishes.has(label):
				var paint:=ShaderMaterial.new()
				var portrait_hand:=key in ["reach","mobile","camera","opera","cradle"] and family=="Skin"
				paint.shader=REACH_SKIN if portrait_hand else SHADE
				if portrait_hand and mat.albedo_texture:
					paint.set_shader_parameter("pigment",mat.albedo_texture)
				paint.set_shader_parameter("base",mat.albedo_color)
				paint.set_shader_parameter("strength",energy)
				if not portrait_hand:paint.set_shader_parameter("part",{"Skin":1,"Enamel":2,"Hardware":3}.get(family,0))
				if family=="Knit":WEAVE.fabric(paint,family)
				finishes[label]=paint
			part.set_surface_override_material(i,finishes[label])
	return contact

static func dim(root:Node3D,amount:float):
	for part:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var mat=part.get_surface_override_material(i)
			if mat is ShaderMaterial and mat.shader in [SHADE,REACH_SKIN]:mat.set_shader_parameter("strength",amount)

static func expression(subject:Node3D)->MeshInstance3D:
	var fit=load_fit("mirror")
	if not fit:return null
	var dressed:=fit.find_child("Body",true,false) as MeshInstance3D
	var original:=subject.figure.find_child("Body",true,false) as MeshInstance3D
	if not original or not dressed or not original.skin or not dressed.skin:
		push_error("Mirror body not found")
		fit.free()
		return null
	# Keep the original whole skeleton, costume and body weights. Only the
	# skinned Body is replaced with the same geometry plus finger poses.
	var paint:=original.get_active_material(0)
	original.mesh=dressed.mesh
	original.set_surface_override_material(0,paint)
	fit.free()
	return original

func setup(device:Node3D):
	prop=device
	name="NyamuGrip"
	index=install(self,"camera",1.)
	if index:channel=index.find_blend_shape_by_name("Click")

func _process(dt:float):
	if channel<0 or not is_instance_valid(index) or not is_instance_valid(prop) or not is_visible_in_tree():return
	var release:Node3D=prop.get("shutter")
	if not is_instance_valid(release):return
	var down:=clampf((40.-release.position.y)/1.95,0.,1.)
	response=maxf(down,lerpf(response,down,1.-exp(-dt*34.)))
	index.set_blend_shape_value(channel,response)
