extends RefCounted
const CUT=preload("res://prologue/joinery.gd")
const HANDS=preload("res://actors/hands.gd")
const COACH="res://episodes/gala/palace/Grip.case"
static var dyes:={}
static func wear(grip:Node3D,model:=COACH):
	for id in ["Outerwear","Wrist"]:
		var ob=CUT.put(grip,id,Vector3.ZERO,.0,model)
		ob.scale=Vector3.ONE*.001
		ob.layers=HANDS.VIEW
		ob.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ob.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		for i in ob.mesh.get_surface_count():
			var cloth=ob.mesh.surface_get_material(i) as StandardMaterial3D
			if not cloth:continue
			if not dyes.has(cloth):
				var family=cloth.resource_name.get_slice("_",0)
				var shade=ShaderMaterial.new()
				shade.shader=HANDS.SHADE
				shade.set_shader_parameter("base",cloth.albedo_color)
				shade.set_shader_parameter("strength",.991)
				shade.set_shader_parameter("portrait",true)
				shade.set_shader_parameter("part",{"Skin":1,"Enamel":2,"Hardware":3}.get(family,0))
				if family=="Knit":HANDS.WEAVE.fabric(shade,family)
				dyes[cloth]=shade
			ob.set_surface_override_material(i,dyes[cloth])
		if id=="Wrist" and ob.get_blend_shape_count():
			ob.set_blend_shape_value(0,.423)
			grip.set_meta("tension",ob)
