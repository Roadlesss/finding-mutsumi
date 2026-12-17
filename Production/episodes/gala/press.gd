extends RefCounted

# Native-resolution depth contours, warmed hands and garnet enamel on glass.
const Silk=preload("res://episodes/gala/palace/silk.gd")

static func expose(game):
	var air:Environment=game.cam.environment
	air.ambient_light_color=Color("91a9cc")
	air.ambient_light_energy=.169
	air.tonemap_exposure=.91
	air.glow_intensity=.186
	air.glow_hdr_threshold=1.45
	air.fog_light_color=Color("283442")
	air.adjustment_saturation=.904
	air.adjustment_contrast=1.034
	game.sun.light_color=Color("c3dbff")
	game.sun.light_energy=.316

func bind(game):
	var cam:Camera3D=game.cam
	var cut:=MeshInstance3D.new()
	cut.name="Drypoint"
	var plate:=QuadMesh.new()
	plate.size=Vector2(2.,2.)
	cut.mesh=plate
	cut.custom_aabb=AABB(Vector3(-32.,-32.,-32.),Vector3.ONE*64.)
	cut.ignore_occlusion_culling=true
	cut.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cut.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	var ink=ShaderMaterial.new()
	ink.shader=preload("res://episodes/gala/engrave.gdshader")
	ink.render_priority=-116
	cut.material_override=ink
	cam.add_child(cut)
	cut.position.z=-1.0
	cut.layers=1<<18
	cam.cull_mask|=cut.layers
	var foot=game._lamp(cam,Vector3(-.16,.21,-.53),"ffd6aa",1.01,.54)
	foot.light_cull_mask=1<<19
	foot.light_volumetric_fog_energy=.0
	foot.light_specular=.68
	var enamel:=ShaderMaterial.new()
	enamel.shader=preload("res://episodes/gala/palace/spinel.gdshader")
	enamel.set_shader_parameter("roughness_chart",Silk.read("metal_plate_02","rough"))
	enamel.set_shader_parameter("tone_chart",Silk.read("metal_plate_02","tone"))
	enamel.set_shader_parameter("grain_chart",Silk.read("metal_plate_02","normal"))
	for prop in game.loge.vase:
		if prop[1].get_meta("kind","")=="carafe":prop[0].set_surface_override_material(0,enamel)
