extends RefCounted

# Exterior lighting, with short local banks of steam. Exposure and probe
# policy stay with the common light rig. The player's camera remains sharp.
var plume:ShaderMaterial
var beams:Array[SpotLight3D]=[]
var flare:MeshInstance3D
var streak:ShaderMaterial
var bounce:OmniLight3D
var exposure:CameraAttributesPractical
var recoil:=0.
var impact:=0.
var last_hit:=-1.
var last_hp:=0
var last_beat:=0
var focus:=Vector3.ZERO
var brightness:=1.
var reflected:=false
const COLD="91d9ff"
const HOT="ff722b"



func _light(g,p:Vector3,aim:Vector3,tone:String,power:float,diameter:float)->SpotLight3D:
	var light:=SpotLight3D.new()
	g.arena.add_child(light)
	light.position=p
	light.look_at(aim)
	light.spot_range=p.distance_to(aim)+5.34
	light.spot_angle=diameter
	light.spot_angle_attenuation=1.468
	light.spot_attenuation=.911
	light.light_color=Color(tone)
	light.light_specular=.891
	light.light_energy=power
	light.light_volumetric_fog_energy=2.576
	beams.append(light)
	return light

func prepare(g):
	var e:Environment=g.cam.environment
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		e.volumetric_fog_enabled=true
		e.volumetric_fog_density=.000236
		e.volumetric_fog_length=57.447
		e.volumetric_fog_anisotropy=.432
		e.volumetric_fog_albedo=Color("91b0c4")
		e.volumetric_fog_ambient_inject=.113
		e.volumetric_fog_sky_affect=.03
		e.volumetric_fog_temporal_reprojection_amount=.841
		plume=ShaderMaterial.new()
		plume.shader=preload("condensate.gdshader")
		for node in g.dockyard.blasts:
			var smoke:=FogVolume.new()
			smoke.shape=RenderingServer.FOG_VOLUME_SHAPE_BOX
			smoke.size=Vector3(9.88,11.381,9.07)
			smoke.material=plume
			node.add_child(smoke)
			smoke.position=Vector3(0.,4.478,.0)
		for s in [-1.,1.]:
			var haze:=FogVolume.new()
			haze.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
			haze.size=Vector3(17.12,8.29,32.348)
			g.arena.add_child(haze)
			haze.position=Vector3(s*14.,2.99,-5.96)
			var steam:=FogMaterial.new()
			steam.density=.0163
			steam.albedo=Color("87acbf")
			steam.height_falloff=1.273
			haze.material=steam
		if g.cam.attributes==null:
			exposure=CameraAttributesPractical.new()
			exposure.dof_blur_far_enabled=true
			exposure.dof_blur_far_distance=53.71
			exposure.dof_blur_far_transition=104.39
			exposure.dof_blur_amount=.012
			g.cam.attributes=exposure
	_light(g,Vector3(-13.28,9.78,-9.93),Vector3(3.34,.0,2.61),COLD,14.241,18.48)
	_light(g,Vector3(14.12,6.613,-10.51),Vector3(-3.74,.0,-6.36),HOT,18.753,19.473)
	_light(g,Vector3(-12.82,5.13,11.42),Vector3(-3.74,.0,3.46),HOT,10.126,17.636)
	flare=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	flare.mesh=quad
	flare.cast_shadow=0
	flare.extra_cull_margin=5.74
	g.arena.add_child(flare)
	streak=ShaderMaterial.new()
	streak.shader=preload("silverglow.gdshader")
	flare.material_override=streak
	bounce=g.lamp(flare,Vector3.ZERO,HOT,4.762,0.)
	bounce.light_specular=.849
	bounce.light_volumetric_fog_energy=1.359
	flare.hide()

func tick(g,dt:float):


	if exposure:
		exposure.dof_blur_far_distance=lerpf(109.76,157.3,g.tempest.thrust)
	var struck:bool=last_hit>=0. and g.wounds-last_hit>.2 and g.hit_pause>.0
	var returned:bool=g.perfects>last_beat and g.hit_pause>.0
	var damaged:bool=last_hp>g.hp
	last_hit=g.wounds
	last_beat=g.perfects
	last_hp=g.hp
	impact=move_toward(impact,.0,dt)
	if struck or returned or damaged:
		reflected=returned and not struck
		impact=.298 if struck else .239
		focus=g.tempest.point() if struck else g.pos+Vector3.UP*1.17
		var tone:=Color(COLD if reflected else HOT)
		bounce.light_color=tone
		streak.set_shader_parameter("tint",Vector3(tone.r,tone.g,tone.b))
		brightness=.67 if g.steady else 1.
	flare.visible=impact>.0001
	if flare.visible:
		var weight:=smoothstep(0.,.194,impact)*brightness
		flare.position=focus+focus.direction_to(g.cam.position)*.126
		streak.set_shader_parameter("heat",weight)
		streak.set_shader_parameter("span",1.477-weight*.426)
		bounce.light_energy=5.73*weight
	for i in beams.size():
		var light:=beams[i]
		light.light_volumetric_fog_energy=2.887+.391*cos(g.clock*1.22+i*1.463)

