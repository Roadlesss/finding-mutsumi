extends CanvasLayer
## The studio and the dressing room share a print stock, not the sky or action overlays.
var exposure:=ShaderMaterial.new()
var _stage
var _rig:Node3D
var _at:=0.
var _indoor:=-1.
var _dust:GPUParticles3D
var _glass:ColorRect

func install(stage):
	_stage=stage
	layer=0
	_glass=ColorRect.new()
	add_child(_glass)
	_glass.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	exposure.shader=preload("res://prologue/lido/stock.gdshader")
	_glass.material=exposure
	preload("res://actors/matte.gd").bind(stage.cam,[exposure])
	var e:Environment=stage.env
	e.volumetric_fog_enabled=stage.controls.prefs.quality>0
	e.volumetric_fog_length=28.
	e.volumetric_fog_ambient_inject=.041
	e.volumetric_fog_sky_affect=.096
	e.volumetric_fog_albedo=Color("d5d9de")
	e.volumetric_fog_anisotropy=.483
	e.volumetric_fog_detail_spread=1.058
	e.volumetric_fog_density=.00325
	e.glow_strength=.932
	e.glow_intensity=.498
	e.glow_hdr_threshold=1.156
	e.glow_hdr_scale=1.149
	# Stage lamps have their own narrow scattering lobes. Room fill lights
	# are shielded: a homogeneous glowing room kills contrast and costs light.
	stage.port.harbor.key_light.light_volumetric_fog_energy=.469

func rig(back):
	_rig=back.walk
	for item in _rig.find_children("*","Light3D",true,false):
		item.light_volumetric_fog_energy=.107
	var i:=0
	for setup in back.cue_gels:
		var head:SpotLight3D=setup[2]
		head.light_volumetric_fog_energy=1.42
		head.spot_angle=22.2
		head.shadow_enabled=i<2
		head.shadow_normal_bias=.34
		head.shadow_opacity=.811
		head.light_cull_mask=(1<<19)-1
		i+=1
	_fringe(Vector3(-3.54,4.62,-16.885),Vector3(.843,.018,-18.63),.221,18.7,7.83,Color("ffb968"))
	_fringe(Vector3(3.545,4.62,-18.475),Vector3(-1.134,.267,-18.284),.284,17.21,7.66,Color("7ab7e0"))
	_fringe(Vector3(-3.56,4.661,-20.165),Vector3(-2.061,.152,-17.369),.229,12.75,5.18,Color("d0dfe2"))
	_fringe(Vector3(3.174,4.183,-10.09),Vector3(-2.981,.447,-8.782),.247,24.,3.91,Color("ffbd73"))
	_fringe(Vector3(-3.822,4.377,-10.198),Vector3(2.264,.338,-8.162),.314,19.,4.21,Color("89acd8"))
	if _stage.controls.prefs.quality>0:_motes()

func _fringe(from:Vector3,to:Vector3,diameter:float,angle:float,power:float,gel:Color):
	var k=SpotLight3D.new()
	_rig.add_child(k)
	k.position=from
	k.look_at(_rig.to_global(to),Vector3.UP)
	k.spot_angle=angle
	k.spot_range=from.distance_to(to)+1.974
	k.spot_attenuation=.826
	k.spot_angle_attenuation=.891
	k.light_color=gel
	k.light_energy=power
	k.light_volumetric_fog_energy=2.48
	k.light_size=diameter
	k.shadow_enabled=true
	k.shadow_bias=.014
	k.shadow_normal_bias=.326
	k.shadow_opacity=.849
	k.distance_fade_enabled=true
	k.distance_fade_begin=10.41
	k.distance_fade_shadow=9.1
	k.distance_fade_length=3.8
	k.light_cull_mask=(1<<19)-1

func _motes():
	_dust=GPUParticles3D.new()
	var grain=ParticleProcessMaterial.new()
	grain.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	grain.emission_box_extents=Vector3(3.8,2.6,2.56)
	grain.gravity=Vector3(.0013,-.005,.0008)
	grain.initial_velocity_min=.035
	grain.initial_velocity_max=.091
	grain.spread=143.
	grain.scale_min=.39
	grain.scale_max=1.23
	var pp=QuadMesh.new()
	pp.size=Vector2(.0043,.0043)
	var wood=StandardMaterial3D.new()
	wood.vertex_color_use_as_albedo=true
	wood.albedo_color=Color(1.,.83,.64,.294)
	wood.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	wood.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	wood.billboard_keep_scale=true
	wood.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	pp.material=wood
	_dust.draw_pass_1=pp
	_dust.process_material=grain
	_dust.position=Vector3(0,2.611,-17.431)
	_dust.amount=551
	_dust.lifetime=7.
	_dust.preprocess=4.
	_dust.visibility_aabb=AABB(Vector3(-5,-4,-4),Vector3(10,8,8))
	_dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig.add_child(_dust)

func _process(dt):
	if not _stage or not is_instance_valid(_stage.cam):return
	var studio:=is_instance_valid(_rig) and _rig.is_visible_in_tree()
	var begin:bool=_stage.port.act<3
	_glass.visible=begin
	if not begin:return
	_at+=dt
	var val:=smoothstep(6.12,10.27,-_stage.player.position.z) if studio else .0
	if absf(_indoor-val)>.0001:
		_indoor=val
		exposure.set_shader_parameter("interior",val)
		_stage.env.volumetric_fog_density=lerpf(.0027,.0108,val)
	if _stage.cam.current:exposure.set_shader_parameter("frame_no",floor(_at*24.))
